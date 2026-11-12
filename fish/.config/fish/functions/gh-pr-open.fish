function __gh_pr_open_has_pr_workflows --argument-names root
    set -l files $root/.github/workflows/*.yml $root/.github/workflows/*.yaml
    test (count $files) -gt 0; or return 1
    awk '
        FNR == 1 { inblock = 0; depth = -1 }
        {
            line = $0
            sub(/(^|[ \t])#.*/, "", line)
            if (line ~ /^[ \t]*$/) next
        }
        line ~ /^("on"|'\''on'\''|on)[ \t]*:/ {
            rest = line
            sub(/^[^:]*:[ \t]*/, "", rest)
            if (rest == "") { inblock = 1; depth = -1; next }
            if (rest ~ /(^|[^A-Za-z0-9_.-])pull_request(_target)?([^A-Za-z0-9_.-]|$)/) { found = 1; exit }
            next
        }
        inblock && line ~ /^[^ \t]/ { inblock = 0 }
        inblock {
            match(line, /^[ \t]*/)
            if (depth < 0) depth = RLENGTH
            if (RLENGTH != depth) next
            if (line ~ /^[ \t]*(-[ \t]*)?pull_request(_target)?[ \t]*(:|$)/) { found = 1; exit }
        }
        END { exit !found }
    ' $files
end

function gh-pr-open --description 'Push the current branch, open a PR with an empty body, then watch its checks'
    set -lx GH_HOST github.com
    if test (count $argv) -ne 1; or test -z "$argv[1]"
        echo 'usage: gh-pr-open <title>' >&2
        return 1
    end
    set -l title $argv[1]

    set -l branch (git branch --show-current 2>/dev/null)
    if test -z "$branch"
        echo 'gh-pr-open: not on a branch' >&2
        return 1
    end
    if contains -- $branch main master
        set -l base $branch
        set branch (string replace -r '^[A-Za-z]+(\([^)]*\))?!?:\s*' '' -- $title | string lower | string replace -ar '[^a-z0-9]+' '-' | string trim -c -)
        if test -z "$branch"
            echo "gh-pr-open: cannot derive a branch name from '$title'" >&2
            return 1
        end
        git fetch origin
        or return $status
        if not git show-ref --verify --quiet refs/remotes/origin/$base
            echo "gh-pr-open: origin/$base does not exist" >&2
            return 1
        end
        if git show-ref --verify --quiet refs/heads/$branch; or git show-ref --verify --quiet refs/remotes/origin/$branch
            echo "gh-pr-open: branch $branch already exists" >&2
            return 1
        end
        git switch -c $branch
        or return $status
        git branch -f $base origin/$base
        or return $status
    end
    set -l root (git rev-parse --show-toplevel)
    or return $status

    git push -u origin $branch
    or return $status
    gh pr create --title $title --body ''
    or return $status

    if not __gh_pr_open_has_pr_workflows $root
        echo 'no PR checks in this repository'
        return 0
    end

    set -l elapsed 0
    while string match -q '*no checks reported*' -- (gh pr checks 2>&1)
        if test $elapsed -ge 60
            echo 'gh-pr-open: no checks registered after 60s' >&2
            return 2
        end
        sleep 5
        set elapsed (math $elapsed + 5)
    end

    gh pr checks --watch
end
