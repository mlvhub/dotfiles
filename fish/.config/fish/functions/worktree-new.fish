function worktree-new --argument-names name --description 'create .worktrees/<name> from the newer of main and origin/main, on a branch of the same name'
    if test (count $argv) -ne 1; or not string match -qr '^[a-z0-9][a-z0-9-]*$' -- $name
        echo 'Usage: worktree-new <name>   (lowercase letters, digits and dashes)' >&2
        return 1
    end

    # The main folder, also when this runs from inside another worktree.
    set -l git_dir (git rev-parse --path-format=absolute --git-common-dir)
    or return 1
    set -l main (path dirname $git_dir)
    set -l dir $main/.worktrees/$name

    if not git -C $main check-ignore -q .worktrees/$name
        echo 'Error: git does not ignore .worktrees/ here. Add it to ~/.gitignore_global.' >&2
        return 1
    end

    # Start from whichever of origin/main and local main has everything the other has.
    set -l start main
    set -l why 'there is no remote called origin.'
    if git -C $main remote get-url origin >/dev/null 2>&1
        if not git -C $main fetch --quiet origin
            echo 'Error: git fetch origin failed, so origin/main may be old. Nothing was created.' >&2
            return 1
        end
        set -l counts (git -C $main rev-list --left-right --count refs/heads/main...refs/remotes/origin/main | string split \t)
        if test (count $counts) -ne 2
            echo 'Error: could not compare local main with origin/main. Nothing was created.' >&2
            return 1
        end
        set -l ahead $counts[1]
        set -l behind $counts[2]
        if test $ahead -gt 0 -a $behind -gt 0
            echo "Error: local main and origin/main have diverged: $ahead commit(s) only on local main, $behind only on origin/main. Nothing was created." >&2
            echo "To join them: git -C $main merge origin/main" >&2
            return 1
        else if test $ahead -gt 0
            set why "it has $ahead commit(s) that are not on origin/main. If this project merges on GitHub, push main before opening the pull request, or they will be part of it."
        else
            set start origin/main
            set why 'local main has the same commits.'
            test $behind -gt 0; and set why "it has $behind commit(s) that local main does not have."
        end
    end
    if test $start = main
        echo "Note: starting from local main: $why"
    else
        echo "Note: starting from origin/main: $why"
    end
    set -l planning (git -C $main status --short -- planning)
    test -n "$planning"; and echo 'Note: planning/ has uncommitted changes, which the worktree will not have.'

    # --no-track: the branch must not have origin/main as its upstream.
    git -C $main worktree add --no-track $dir -b $name $start
    or return 1

    # Files git ignores that this project needs, one path per line.
    if test -f $main/.worktreeinclude
        for item in (string match -rv '^\s*(#|$)' < $main/.worktreeinclude)
            if test -e $main/$item
                mkdir -p (path dirname $dir/$item)
                cp -r $main/$item $dir/$item
                echo "copied $item"
            else
                echo "Note: $item is in .worktreeinclude but does not exist."
            end
        end
    end

    # The project's own setup, run inside the worktree with the main folder as its argument.
    if test -x $dir/scripts/worktree-setup
        pushd $dir
        ./scripts/worktree-setup $main
        set -l code $status
        popd
        if test $code -ne 0
            echo "Error: scripts/worktree-setup failed. The worktree exists at $dir" >&2
            return $code
        end
    end

    echo "Ready: $dir"
    cd $dir
end
