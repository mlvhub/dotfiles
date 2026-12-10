function gh-pr-checks --description 'Wait up to 60s for the current branch'"'"'s PR checks to register, then watch them'
    set -lx GH_HOST github.com
    if test (count $argv) -ne 0
        echo 'usage: gh-pr-checks   (watches the checks of the PR for the current branch)' >&2
        return 1
    end

    set -l elapsed 0
    while string match -q '*no checks reported*' -- (gh pr checks 2>&1)
        if test $elapsed -ge 60
            echo 'gh-pr-checks: no checks registered after 60s' >&2
            return 2
        end
        sleep 5
        set elapsed (math $elapsed + 5)
    end

    gh pr checks --watch
end
