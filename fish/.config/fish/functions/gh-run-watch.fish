function gh-run-watch --description 'Wait for a workflow run on a commit or branch, then watch it to completion'
    set -lx GH_HOST github.com
    set -l usage 'usage: gh-run-watch <repo> <workflow> (--commit <sha> | --branch <ref>) [--wait <seconds, default 120>]'

    argparse --name gh-run-watch 'commit=' 'branch=' 'wait=' -- $argv
    or begin
        echo $usage >&2
        return 1
    end

    if test (count $argv) -ne 2
        echo $usage >&2
        return 1
    end
    if set -q _flag_commit; and set -q _flag_branch
        echo $usage >&2
        return 1
    end
    if not set -q _flag_commit; and not set -q _flag_branch
        echo $usage >&2
        return 1
    end

    set -l repo $argv[1]
    set -l workflow $argv[2]
    set -l wait 120
    if set -q _flag_wait
        if not string match -qr '^[0-9]+$' -- $_flag_wait
            echo $usage >&2
            return 1
        end
        set wait $_flag_wait
    end

    set -l filter
    set -l ref
    if set -q _flag_commit
        set filter --commit $_flag_commit
        set ref $_flag_commit
    else
        set filter --branch $_flag_branch
        set ref $_flag_branch
    end

    set -l elapsed 0
    set -l id
    while true
        set id (gh run list --repo $repo --workflow $workflow $filter --limit 1 --json databaseId --jq '.[0].databaseId' 2>/dev/null)
        test -n "$id"; and break
        if test $elapsed -ge $wait
            echo "no $workflow run for $ref after $wait"s >&2
            return 2
        end
        sleep 5
        set elapsed (math $elapsed + 5)
    end

    gh run watch $id --repo $repo --exit-status --compact
end
