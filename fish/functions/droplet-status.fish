# droplet-status: a colorful memory overview of an app droplet.
#
# Finds servers the same way list-app-servers does (IPs in Kamal deploy.yml
# files under ~/Developer), lets you pick one, then makes one SSH round trip
# and renders everything locally. An argument skips the menu: an app name, an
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
        set -l probes (mktemp -d)
        for ip in $ips
            sh -c "nc -z -G 2 $ip 22 >/dev/null 2>&1 && touch $probes/$ip" &
        end
        wait 2>/dev/null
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
        docker stats --no-stream --format "{{.Name}}\t{{.MemUsage}}\t{{.CPUPerc}}" 2>/dev/null
    '
    set -l raw
    if isatty stderr
        # Not gum spin: it queries the terminal's keyboard protocol without
        # ever reading the reply, so the tty echoes "^[[?1u" next to the
        # title (gum 2.0, tea.WithInput(nil) in spin/command.go).
        set -l out (mktemp)
        ssh -o ConnectTimeout=6 $ssh_target $remote >$out 2>/dev/null &
        set -l frames ⠋ ⠙ ⠹ ⠸ ⠼ ⠴ ⠦ ⠧ ⠇ ⠏
        set -l i 1
        while jobs -q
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
    if test $status -ne 0; or test (count $raw) -lt 4
        gum style --foreground 1 "Could not reach $ssh_target (or it answered gibberish)." >&2
        return 1
    end

    # Split the sections back apart.
    set -l section 1
    set -l hostname_line ""
    set -l free_lines
    set -l uptime_line ""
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
                set -a stat_lines $line
        end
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

    # The banner, then the whole report in one rounded card.
    echo
    cfonts $hostname_line -f tiny -c white,yellow -s
    echo
    begin
        set_color cyan
        set -l up_load (string match -r 'up\s+(.+),\s*\d+ users?,\s*load average:\s*(.+)$' -- $uptime_line)
        printf "%s" $target
        if test -n "$label"
            printf " · %s" $label
        end
        if test (count $up_load) -eq 3
            printf " · up %s · load %s" $up_load[2] $up_load[3]
        end
        printf "\n\n"
        set_color normal

        # System rows: RAM and swap, with a wide gauge each.
        _droplet_status_gauge RAM $mem_used $mem_total
        printf "   "
        set_color cyan
        printf "(%s available)\n" (_droplet_status_human $mem_avail)
        set_color normal
        if test $swap_total -gt 0
            _droplet_status_gauge SWAP $swap_used $swap_total
            echo
        end
        echo

        if test (count $stat_lines) -eq 0
            set_color cyan
            echo "No containers running."
            set_color normal
        else
            set_color yellow
            printf "%-24s %9s %6s  %-12s %s\n" APP MEM "%" "" CPU
            set_color normal
            for row in $sorted
                set -l f (string split \t $row)
                set -l pct (math -s 1 "100 * $f[1] / $mem_total")
                printf "%-24s " $f[2]
                set_color brcyan
                printf "%9s " (_droplet_status_human $f[1])
                set_color normal
                printf "%5.1f%% " $pct
                _droplet_status_bar (math "100 * $f[1] / max(1, $max_bytes)") 12 $pct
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
    grep -rE '([0-9]{1,3}\.){3}[0-9]{1,3}' --include='deploy.yml' ~/Developer 2>/dev/null |
        grep -vE '127\.0\.0\.1|192\.168\.[0-9]{1,3}\.[0-9]{1,3}' |
        grep -v '#' |
        awk -F/ '{for(i=1;i<=NF;i++) if($i=="config") proj=$(i-1)}
                 match($0, /[0-9]+\.[0-9]+\.[0-9]+\.[0-9]+/) {print proj "\t" substr($0, RSTART, RLENGTH)}' |
        sort -u
end

# A labeled full-width gauge: "RAM   ████████░░░░░░░  40%  779 MiB / 1.9 GiB"
function _droplet_status_gauge --argument-names label used total
    set -l pct (math -s 1 "100 * $used / max(1, $total)")
    set_color --bold
    printf "%-5s " $label
    set_color normal
    _droplet_status_bar $pct 28 $pct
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
