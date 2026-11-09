function gh-failed-log --description 'Print and copy the last 60 lines of a failed run log'
    set -lx GH_HOST github.com
    if test (count $argv) -gt 1; or begin; test (count $argv) -eq 1; and not string match -qr '^[0-9]+$' -- $argv[1]; end
        echo 'usage: gh-failed-log [<run-id>]   (default: latest failed run on the current branch)' >&2
        return 1
    end

    set -l id $argv[1]
    if test -z "$id"
        set -l branch (git branch --show-current 2>/dev/null)
        if test -z "$branch"
            echo 'gh-failed-log: not on a branch' >&2
            return 1
        end
        set id (gh run list --branch $branch --status failure --limit 1 --json databaseId --jq '.[0].databaseId')
        or return $status
        if test -z "$id"
            echo "gh-failed-log: no failed run on $branch" >&2
            return 1
        end
    end

    set -l log (gh run view $id --log-failed | tail -n 60)
    set -l rc $pipestatus[1]
    if test $rc -ne 0
        return $rc
    end
    if test (count $log) -eq 0
        echo "gh-failed-log: run $id has no failed-step log" >&2
        return 1
    end

    printf '%s\n' $log
    printf '%s\n' $log | wl-copy
    echo "gh-failed-log: copied last "(count $log)" lines of run $id" >&2
end
