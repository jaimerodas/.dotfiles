function update-deps --description 'Update deps (bundler or Go modules), run tests, commit, push, and kamal deploy'
    if not git rev-parse --is-inside-work-tree >/dev/null 2>&1
        __ud_err "Not inside a git repository."
        return 1
    end

    set -l kind
    set -l lockfiles
    if test -f Gemfile
        set kind ruby
        set lockfiles Gemfile Gemfile.lock
    else if test -f go.mod
        set kind go
        set lockfiles go.mod go.sum
    else
        __ud_err "No Gemfile or go.mod here — run this from the project root."
        return 1
    end

    set -l default_branch (git symbolic-ref --short refs/remotes/origin/HEAD 2>/dev/null | string replace 'origin/' '')
    test -n "$default_branch"; or set default_branch main

    # Stash anything pending (including untracked) so we start clean
    set -l stashed 0
    if test -n "$(git status --porcelain)"
        __ud_step "Stashing local changes"
        git stash push -u -m "update-deps autostash"; or return 1
        set stashed 1
    end

    if test "$(git branch --show-current)" != "$default_branch"
        __ud_step "Switching to $default_branch"
        if not git checkout $default_branch
            __ud_err "Could not check out $default_branch."
            __ud_stash_hint $stashed
            return 1
        end
    end

    __ud_step "Pulling latest $default_branch"
    if not git pull --ff-only
        __ud_err "Pull failed ($default_branch has diverged from origin?). Fix that first."
        __ud_stash_hint $stashed
        return 1
    end

    __ud_step "Updating dependencies"
    if not __ud_update_$kind
        __ud_err "Dependency update failed."
        __ud_stash_hint $stashed
        return 1
    end

    if git diff --quiet $lockfiles
        set_color green
        echo "Already up to date — nothing to commit."
        set_color normal
        __ud_unstash $stashed
        return 0
    end

    __ud_step "Running tests"
    if not __ud_test_$kind
        __ud_err "Tests failed. Changes to $lockfiles left in place for inspection."
        echo "To bail out: git checkout $lockfiles"
        __ud_stash_hint $stashed
        return 1
    end

    __ud_step "Changes"
    __ud_summary_$kind

    read -l -P "Commit and push? [y/N] " answer
    if test "$answer" != y
        echo "Aborted. Changes to $lockfiles left in place."
        echo "To bail out: git checkout $lockfiles"
        __ud_stash_hint $stashed
        return 1
    end

    # Match the repo's language: if "Actualiza dependencias" shows up anywhere in
    # the history, this is a Spanish-language repo, however long ago that was.
    set -l commit_msg "Update dependencies"
    if test -n "$(git log --all --regexp-ignore-case --grep='Actualiza dependencias' --max-count=1 --format=%h)"
        set commit_msg "Actualiza dependencias"
    end

    __ud_step "Committing and pushing"
    git add $lockfiles
    and git commit -m $commit_msg
    and git push
    or begin
        __ud_err "Commit or push failed."
        __ud_stash_hint $stashed
        return 1
    end

    if test -f config/deploy.yml
        read -l -P "kamal deploy now? [y/N] " answer
        if test "$answer" = y
            if not __ud_ensure_docker
                __ud_err "Deploy skipped — the commit is already pushed. Start Docker and run kamal deploy manually."
                __ud_stash_hint $stashed
                return 1
            end
            if not kamal deploy
                __ud_err "Deploy failed. The commit is already pushed; use kamal rollback if needed."
                __ud_stash_hint $stashed
                return 1
            end
            __ud_stop_docker
        else
            echo "Skipping deploy — the commit is already pushed and CI will run."
        end
    else
        echo "No config/deploy.yml — skipping deploy."
    end

    __ud_unstash $stashed
    set_color green
    echo "Done."
    set_color normal
end

function __ud_update_ruby
    bundle update --all
end

function __ud_update_go
    # go get can't see behind build tags (no -tags flag), so `-u ./...` alone
    # misses direct deps that only tagged files import (e.g. a chromedp test
    # suite behind //go:build browser). Updating every direct module from
    # go.mod explicitly covers those; -u also pulls their deps forward.
    set -l direct (go list -m -f '{{if and (not .Indirect) (not .Main)}}{{.Path}}{{end}}' all | string match -r '.+')
    go get -u ./...
    and begin
        test -z "$direct"; or go get -u $direct
    end
    # Tool directives (staticcheck, govulncheck, ...) are their own dep set.
    and begin
        not grep -q '^tool' go.mod; or go get -u tool
    end
    # A pinned toolchain goes to its latest patch release — this is what fixes
    # the stdlib CVEs govulncheck reports.
    and begin
        not grep -q '^toolchain ' go.mod; or go get toolchain@patch
    end
    and go mod tidy
end

function __ud_test_ruby
    if test -d spec
        bundle exec rspec
    else if test -f bin/rails
        bin/rails test
    else
        bundle exec rake test
    end
end

function __ud_test_go
    if test -x script/test
        ./script/test
    else
        go test ./...
    end
end

function __ud_summary_ruby
    git diff Gemfile.lock | ruby -e '
        old = {}; new = {}
        STDIN.each do |l|
            next unless l =~ /^([-+])    (\S+) \((\d[^)]*)\)$/
            ($1 == "-" ? old : new)[$2] = $3
        end
        (old.keys | new.keys).sort.each do |g|
            o, n = old[g], new[g]
            if o && n then puts "  #{g}: #{o} -> #{n}"
            elsif n   then puts "  #{g}: added #{n}"
            else           puts "  #{g}: removed (was #{o})"
            end
        end
    '
end

function __ud_summary_go
    # go.sum is noise; go.mod names every module that moved. Requires are
    # tab-indented "path vX.Y.Z"; go/toolchain directives sit at column one.
    git diff go.mod | ruby -e '
        old = {}; new = {}
        STDIN.each do |l|
            if l =~ /^([-+])\t(\S+) (v\S+)/ or l =~ /^([-+])(go|toolchain) (\S+)/
                ($1 == "-" ? old : new)[$2] = $3
            end
        end
        (old.keys | new.keys).sort.each do |g|
            o, n = old[g], new[g]
            next if o == n
            if o && n then puts "  #{g}: #{o} -> #{n}"
            elsif n   then puts "  #{g}: added #{n}"
            else           puts "  #{g}: removed (was #{o})"
            end
        end
    '
end

function __ud_step
    set_color --bold blue
    echo "==> $argv"
    set_color normal
end

function __ud_err
    set_color red
    echo $argv >&2
    set_color normal
end

function __ud_stash_hint --argument-names stashed
    if test "$stashed" = 1
        set_color yellow
        echo 'Your local changes are still stashed — restore them with: git stash pop'
        set_color normal
    end
end

function __ud_ensure_docker
    set -e __ud_started_docker
    if docker info >/dev/null 2>&1
        return 0
    end
    __ud_step "Docker API not available — starting OrbStack"
    if type -q orb
        orb start
    else
        open -a OrbStack
    end
    or begin
        __ud_err "Could not start OrbStack."
        return 1
    end
    for i in (seq 60)
        if docker info >/dev/null 2>&1
            set -g __ud_started_docker 1
            return 0
        end
        sleep 1
    end
    __ud_err "Docker API still not responding after 60s."
    return 1
end

# Stop OrbStack again, but only if __ud_ensure_docker was the one who started it
function __ud_stop_docker
    if not set -q __ud_started_docker
        return 0
    end
    set -e __ud_started_docker
    __ud_step "Stopping OrbStack (it was not running before)"
    if type -q orb
        orb stop
    else
        osascript -e 'quit app "OrbStack"' >/dev/null
    end
end

function __ud_unstash --argument-names stashed
    if test "$stashed" = 1
        __ud_step "Restoring stashed changes"
        if not git stash pop
            __ud_err "git stash pop hit conflicts — your changes are safe in the stash (git stash list)."
            return 1
        end
    end
end
