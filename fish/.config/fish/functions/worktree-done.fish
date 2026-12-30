function worktree-done --argument-names name --description 'after the merge: delete .worktrees/<name> and its branch'
    if test (count $argv) -ne 1
        echo 'Usage: worktree-done <name>' >&2
        return 1
    end

    # The main folder, also when this runs from inside the worktree.
    set -l git_dir (git rev-parse --path-format=absolute --git-common-dir)
    or return 1
    set -l main (path dirname $git_dir)
    set -l dir $main/.worktrees/$name

    if not test -d $dir
        echo "Error: no worktree at $dir" >&2
        return 1
    end

    set -l branch (git -C $dir branch --show-current)
    if test -z "$branch"
        echo 'Error: the worktree is not on a branch, so its PR cannot be checked.' >&2
        return 1
    end

    # Uncommitted work outside the workflow's own folders is never deleted.
    set -l work (git -C $dir status --short -- . ':(exclude)tasks' ':(exclude)quality_reports')
    if test -n "$work"
        echo 'Error: uncommitted work in the worktree:' >&2
        printf '  %s\n' $work >&2
        return 1
    end

    # The merged PR must hold exactly the commit this branch is on.
    set -l merged (env -C $main GH_HOST=github.com gh pr list --head $branch --state merged --json headRefOid --jq '.[].headRefOid')
    or return 1
    if not contains -- (git -C $dir rev-parse HEAD) $merged
        echo "Error: no merged PR has the last commit of $branch." >&2
        return 1
    end

    echo "Deletes $dir (with its tasks/ and quality_reports/) and the branch $branch."
    echo 'Run /compound first if you want to keep its lessons.'
    read --local --prompt-str 'Delete? [y/N] ' answer
    or return 1
    string match -qi y -- $answer; or return 1

    cd $main
    git worktree remove --force $dir
    and git branch -D $branch
end
