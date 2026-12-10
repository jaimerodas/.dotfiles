function dotenvload --argument-names file
    set -q file[1]; or set file .env
    if not test -f $file
        echo ".env file not found: $file" >&2
        return 1
    end

    for line in (string split \n -- (string trim < $file))
        # skip blanks and comments
        if test -z "$line"; or string match -qr '^\s*#' -- $line
            continue
        end

        # allow "export KEY=VAL"
        set line (string replace -r '^\s*export\s+' '' -- $line)

        # split on FIRST "="
        set -l kv (string split -m1 '=' -- $line)
        if test (count $kv) -lt 2
            continue
        end

        set -l k (string trim -- $kv[1])
        set -l v (string trim -- $kv[2])

        # strip one matching pair of surrounding quotes (either ' or ")
        if test (string length -- $v) -ge 2
            set -l first (string sub -s 1 -l 1 -- $v)
            set -l last  (string sub -s (string length -- $v) -l 1 -- $v)
            if test "$first" = "'" -a "$last" = "'"
                set v (string sub -s 2 -l (math (string length -- $v) - 2) -- $v)
            else if test "$first" = '"' -a "$last" = '"'
                set v (string sub -s 2 -l (math (string length -- $v) - 2) -- $v)
            end
        end

        # export globally so variables persist after the function returns
        set -gx $k $v
    end
end
