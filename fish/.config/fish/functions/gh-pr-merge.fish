function gh-pr-merge --description 'Squash-merge the current branch'"'"'s PR under its title, delete the branch, fast-forward'
    set -lx GH_HOST github.com
    if test (count $argv) -ne 0
        echo 'usage: gh-pr-merge   (merges the open PR for the current branch)' >&2
        return 1
    end

    set -l branch (git branch --show-current 2>/dev/null)
    if test -z "$branch"
        echo 'gh-pr-merge: not on a branch' >&2
        return 1
    end

    set -l pr (gh pr view --json state,title --jq '.state, .title' 2>/dev/null)
    if test "$pr[1]" != OPEN
        echo "gh-pr-merge: $branch has no open PR" >&2
        return 1
    end
    set -l title (string join \n -- $pr[2..])

    gh pr merge --squash --delete-branch --subject $title --body ''
    or return $status
    git pull --ff-only
    or return $status

    git rev-parse --short HEAD
end
