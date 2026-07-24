function update-deps --description 'Update gems, run tests, commit, push, and kamal deploy'
    if not git rev-parse --is-inside-work-tree >/dev/null 2>&1
        __ud_err "Not inside a git repository."
        return 1
    end
    if not test -f Gemfile
        __ud_err "No Gemfile here — run this from the project root."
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
    if not bundle update --all
        __ud_err "bundle update failed."
        __ud_stash_hint $stashed
        return 1
    end

    if git diff --quiet Gemfile.lock
        set_color green
        echo "Already up to date — nothing to commit."
        set_color normal
        __ud_unstash $stashed
        return 0
    end

    __ud_step "Running tests"
    set -l tests_ok 1
    if test -d spec
        bundle exec rspec; or set tests_ok 0
    else if test -f bin/rails
        bin/rails test; or set tests_ok 0
    else
        bundle exec rake test; or set tests_ok 0
    end
    if test $tests_ok -eq 0
        __ud_err "Tests failed. Gemfile.lock changes left in place for inspection."
        echo "To bail out: git checkout Gemfile.lock"
        __ud_stash_hint $stashed
        return 1
    end

    __ud_step "Gem changes"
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

    read -l -P "Commit and push? [y/N] " answer
    if test "$answer" != y
        echo "Aborted. Gemfile.lock changes left in place."
        echo "To bail out: git checkout Gemfile.lock"
        __ud_stash_hint $stashed
        return 1
    end

    set -l commit_msg "Update dependencies"
    if git log --oneline -15 | grep -q "Actualiza dependencias"
        set commit_msg "Actualiza dependencias"
    end

    __ud_step "Committing and pushing"
    git add Gemfile Gemfile.lock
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
