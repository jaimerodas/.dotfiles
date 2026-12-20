# droplet-status: a colorful memory overview of an app droplet.
#
# Finds servers in the Kamal deploy.yml files under ~/Developer, lets you
# pick one, then makes one SSH round trip and renders everything locally,
# fitted to the window's width. An argument skips the menu: an app name, an
# IP, or anything else (passed straight to ssh, so `droplet-status maia`
# works via ~/.ssh/config).

function droplet-status --description "Memory overview of an app droplet"
    set -l target
    set -l label

    # Discover "app<TAB>ip" pairs, then group apps by ip.
    set -l ips
    set -l apps
    for line in (_droplet_status_servers)
        set -l parts (string split \t $line)
        if set -l idx (contains -i -- $parts[2] $ips)
            set apps[$idx] "$apps[$idx], $parts[1]"
        else
            set -a ips $parts[2]
            set -a apps $parts[1]
        end
    end

    if set -q argv[1]
        if set -l idx (contains -i -- $argv[1] $ips)
            set target $ips[$idx]
            set label $apps[$idx]
        else
            # Maybe it's an app name; otherwise hand it to ssh as-is.
            set target $argv[1]
            for idx in (seq (count $ips))
                if contains -- $argv[1] (string split ', ' $apps[$idx])
                    set target $ips[$idx]
                    set label $apps[$idx]
                    break
                end
            end
        end
    else if test (count $ips) -eq 1
        set target $ips[1]
        set label $apps[1]
    else if test (count $ips) -eq 0
        echo "No servers found in ~/Developer deploy.yml files." >&2
        return 1
    else
        # Probe port 22 in parallel so a decommissioned droplet shows as such
        # (mundialito's deploy.yml outlived its droplet).
        # Wait on these pids only: a bare wait also waits for the shell's other jobs.
        set -l probes (mktemp -d)
        set -l pids
        for ip in $ips
            sh -c "nc -z -G 2 $ip 22 >/dev/null 2>&1 && touch $probes/$ip" &
            set -a pids $last_pid
        end
        wait $pids 2>/dev/null
        set -l options
        for idx in (seq (count $ips))
            if test -e $probes/$ips[$idx]
                set -a options (printf '● %-16s %s' $ips[$idx] $apps[$idx])
            else
                set -a options (printf '○ %-16s %s (unreachable)' $ips[$idx] $apps[$idx])
            end
        end
        rm -rf $probes
        set -l chosen (gum choose --header "Which droplet?" --cursor "→ " \
            --cursor.foreground 3 --header.foreground 6 $options)
        set -l idx (contains -i -- "$chosen" $options)
        if test -z "$chosen"; or test -z "$idx"
            return 1
        end
        set target $ips[$idx]
        set label $apps[$idx]
    end

    # One round trip. Sections are separated by === so parsing stays dumb.
    set -l ssh_target $target
    if string match -qr '^\d+\.\d+\.\d+\.\d+$' -- $target
        set ssh_target root@$target
    end
    set -l remote '
        hostname; echo ===
        free -b; echo ===
        uptime; echo ===
        df -P -B1 /; echo ===
        docker stats --no-stream --format "{{.Name}}\t{{.MemUsage}}\t{{.CPUPerc}}" 2>/dev/null
    '
    set -l raw
    if isatty stderr
        # Not gum spin: it queries the terminal's keyboard protocol without
        # ever reading the reply, so the tty echoes "^[[?1u" next to the
        # title (gum 2.0, tea.WithInput(nil) in spin/command.go).
        set -l out (mktemp)
        ssh -o ConnectTimeout=6 $ssh_target $remote >$out 2>/dev/null &
        set -l pid $last_pid
        set -l frames ⠋ ⠙ ⠹ ⠸ ⠼ ⠴ ⠦ ⠧ ⠇ ⠏
        set -l i 1
        while jobs -q $pid
            set_color magenta >&2
            printf '\r%s ' $frames[$i] >&2
            set_color normal >&2
            printf 'Asking %s…' $ssh_target >&2
            set i (math "$i % "(count $frames)" + 1")
            sleep 0.08
        end
        printf '\r\033[K' >&2
        set raw (cat $out)
        rm -f $out
    else
        set raw (ssh -o ConnectTimeout=6 $ssh_target $remote 2>/dev/null)
    end

    # Split the sections back apart.
    set -l section 1
    set -l hostname_line ""
    set -l free_lines
    set -l uptime_line ""
    set -l df_lines
    set -l stat_lines
    for line in $raw
        if test "$line" = "==="
            set section (math $section + 1)
            continue
        end
        switch $section
            case 1
                set hostname_line $line
            case 2
                set -a free_lines $line
            case 3
                set uptime_line $line
            case 4
                set -a df_lines $line
            case 5
                set -a stat_lines $line
        end
    end
    # Every separator arrived, or ssh failed somewhere along the way.
    if test $section -lt 5
        gum style --foreground 1 "Could not reach $ssh_target (or it answered gibberish)." >&2
        return 1
    end

    # free -b: Mem: total used free shared buff/cache available / Swap: total used free
    set -l mem_total 0
    set -l mem_avail 0
    set -l swap_total 0
    set -l swap_used 0
    for line in $free_lines
        set -l f (string split -n ' ' $line)
        switch $f[1]
            case 'Mem:'
                set mem_total $f[2]
                set mem_avail $f[7]
            case 'Swap:'
                set swap_total $f[2]
                set swap_used $f[3]
        end
    end
    set -l mem_used (math $mem_total - $mem_avail)

    # df -P: Filesystem 1-blocks Used Available Capacity Mounted-on
    # Total is used + available, as df's Capacity counts it: root's reserved
    # blocks would otherwise keep a full disk at ~95%.
    set -l df (string split -n ' ' -- $df_lines[2])
    set -l disk_used $df[3]
    set -l disk_total (math $df[3] + $df[4])

    # Containers, biggest first, each bar scaled to the hungriest one.
    set -l rows
    set -l accounted 0
    for line in $stat_lines
        set -l f (string split \t $line)
        set -l name (string replace -r -- '-[0-9a-f]{12,}$' '' $f[1])
        set name (string replace -r -- '-(web|job|worker|cron)$' '' $name)
        set -l bytes (_droplet_status_to_bytes (string split -n ' ' $f[2])[1])
        set accounted (math $accounted + $bytes)
        set -a rows (string join \t $bytes $name $f[3])
    end
    # Whatever RAM is in use but not in a container: the OS, sshd, backups...
    set -l other (math "max(0, $mem_used - $accounted)")
    set -a rows (string join \t $other "(system)" —)
    set -l sorted (printf '%s\n' $rows | sort -t \t -k1 -rn)
    set -l max_bytes (string split \t $sorted[1])[1]

    # Fit the window. The card's frame takes 7 columns.
    set -l inner (math $COLUMNS - 7)

    # Gauge rows: label (6) + percent (9) + "103.4 GiB / 160.0 GiB" (21) + bar.
    # "(X available)" follows RAM's gauge, or drops below it to leave the bar 20.
    set -l avail "("(_droplet_status_human $mem_avail)" available)"
    set -l gauge_w (math "min(40, $inner - 36 - 3 - "(string length -- $avail)")")
    set -l avail_below false
    if test $gauge_w -lt 20
        set avail_below true
        # shortcut: under ~53 columns the gauge rows wrap, fine until a phone-sized window matters.
        set gauge_w (math "max(10, min(40, $inner - 36))")
    end

    # Container table: name + MEM, % and CPU (26) + a bar if 8 or more fit.
    # Names shrink to 8, and below that the table goes.
    set -l name_w 8
    for row in $sorted
        set -l n (string length -- (string split \t $row)[2])
        test $n -gt $name_w; and set name_w $n
    end
    set name_w (math "min(24, $name_w)")
    set -l bar_w (math "min(20, $inner - $name_w - 27)")
    if test $bar_w -lt 8
        set bar_w 0
        set name_w (math "min($name_w, $inner - 26)")
    end

    # The banner, then the whole report in one rounded card. cfonts wraps at
    # 80 columns whatever the window, so a narrower one gets plain text.
    set -l banner (cfonts $hostname_line -f tiny -c white,yellow -s </dev/null)
    set -l banner_w 0
    for line in $banner
        set -l w (string length --visible -- $line)
        test $w -gt $banner_w; and set banner_w $w
    end
    echo
    if test $banner_w -le $COLUMNS
        printf '%s\n' $banner
    else
        set_color --bold yellow
        echo $hostname_line
        set_color normal
    end
    echo
    begin
        # Where and how long up: one line if it fits, else two, each shortened.
        set -l where $target
        test -n "$label"; and set where "$target · $label"
        set -l header $where
        set -l up_load (string match -r 'up\s+(.+),\s*\d+ users?,\s*load average:\s*(.+)$' -- $uptime_line)
        if test (count $up_load) -eq 3
            set -l since "up $up_load[2] · load $up_load[3]"
            set header "$where · $since"
            if test (string length -- $header) -gt $inner
                set header $where $since
            end
        end
        set_color cyan
        printf '%s\n' (string shorten -m $inner -- $header)
        echo
        set_color normal

        # System rows: RAM, swap and disk, with a wide gauge each.
        _droplet_status_gauge RAM $mem_used $mem_total $gauge_w
        set_color cyan
        if test $avail_below = true
            printf "\n      %s\n" $avail
        else
            printf "   %s\n" $avail
        end
        set_color normal
        if test $swap_total -gt 0
            _droplet_status_gauge SWAP $swap_used $swap_total $gauge_w
            echo
        end
        _droplet_status_gauge DISK $disk_used $disk_total $gauge_w
        echo
        echo

        if test (count $stat_lines) -eq 0
            set_color cyan
            echo "No containers running."
            set_color normal
        else if test $name_w -lt 8
            set_color cyan
            printf '%s\n' (string shorten -m $inner -- (count $stat_lines)" containers, too narrow to list")
            set_color normal
        else
            set -l gap ""
            test $bar_w -gt 0; and set gap (string repeat -n (math $bar_w + 1) ' ')
            set_color yellow
            printf "%s %9s %6s%s  CPU\n" (string pad -r -w $name_w APP) MEM "%" "$gap"
            set_color normal
            for row in $sorted
                set -l f (string split \t $row)
                set -l pct (math -s 1 "100 * $f[1] / $mem_total")
                printf "%s " (string pad -r -w $name_w -- (string shorten -m $name_w -- $f[2]))
                set_color brcyan
                printf "%9s " (_droplet_status_human $f[1])
                set_color normal
                printf "%5.1f%%" $pct
                if test $bar_w -gt 0
                    printf " "
                    _droplet_status_bar (math "100 * $f[1] / max(1, $max_bytes)") $bar_w $pct
                end
                set_color cyan
                printf "  %s\n" $f[3]
                set_color normal
            end
        end
    end | _droplet_status_box
    echo
end

# A rounded card around stdin. gum style would be the obvious tool, but it
# strips ANSI codes from its input, which would flatten every color inside.
function _droplet_status_box
    set -l lines
    while read -l line
        set -a lines $line
    end
    set -l width 0
    for line in $lines
        set -l w (string length --visible -- $line)
        test $w -gt $width; and set width $w
    end
    set_color yellow
    echo " ╭"(string repeat -n (math $width + 4) ─)"╮"
    for line in $lines
        set -l pad (math "$width - "(string length --visible -- $line)" + 2")
        printf " │  "
        set_color normal
        printf '%s' $line
        set_color yellow
        printf "%s│\n" (string repeat -n $pad ' ')
    end
    echo " ╰"(string repeat -n (math $width + 4) ─)"╯"
    set_color normal
end

function _droplet_status_servers
    # Strip comments first, so "- 1.2.3.4  # web" still counts.
    grep -rE '([0-9]{1,3}\.){3}[0-9]{1,3}' --include='deploy.yml' ~/Developer 2>/dev/null |
        sed 's/#.*//' |
        grep -vE '127\.0\.0\.1|192\.168\.[0-9]{1,3}\.[0-9]{1,3}' |
        awk -F/ '{for(i=1;i<=NF;i++) if($i=="config") proj=$(i-1)}
                 match($0, /[0-9]+\.[0-9]+\.[0-9]+\.[0-9]+/) {print proj "\t" substr($0, RSTART, RLENGTH)}' |
        sort -u
end

# A labeled gauge, its bar $width wide: "RAM   ████████░░░░░░░  40%  779 MiB / 1.9 GiB"
function _droplet_status_gauge --argument-names label used total width
    set -l pct (math -s 1 "100 * $used / max(1, $total)")
    set_color --bold
    printf "%-5s " $label
    set_color normal
    _droplet_status_bar $pct $width $pct
    printf " %5.1f%%  " $pct
    set_color brcyan
    printf "%s" (_droplet_status_human $used)
    set_color cyan
    printf " / %s" (_droplet_status_human $total)
    set_color normal
end

# A bar $width wide, $fill_pct full, colored by $heat_pct (green→yellow→red).
function _droplet_status_bar --argument-names fill_pct width heat_pct
    set -l filled (math "round($width * min(100, $fill_pct) / 100)")
    set -l heat (math "round($heat_pct)")
    if test $heat -ge 85
        set_color brred
    else if test $heat -ge 60
        set_color bryellow
    else
        set_color brgreen
    end
    printf '%s' (string repeat -n $filled █)
    set_color white
    printf '%s' (string repeat -n (math $width - $filled) ░)
    set_color normal
end

function _droplet_status_human --argument-names bytes
    awk -v b=$bytes 'BEGIN {
        if (b >= 1073741824) printf "%.1f GiB", b / 1073741824
        else if (b >= 1048576) printf "%.0f MiB", b / 1048576
        else if (b >= 1024) printf "%.0f KiB", b / 1024
        else printf "%d B", b
    }'
end

# "178.7MiB" → bytes. docker stats only speaks human.
function _droplet_status_to_bytes --argument-names s
    set -l m (string match -r '^([0-9.]+)([A-Za-z]*)' -- $s)
    set -l num $m[2]
    switch "$m[3]"
        case GiB GB
            math -s 0 "$num * 1073741824"
        case MiB MB
            math -s 0 "$num * 1048576"
        case KiB kB KB
            math -s 0 "$num * 1024"
        case '*'
            math -s 0 $num
    end
end
