function worktree-new --argument-names name --description 'create .worktrees/<name> from origin/main, on a branch of the same name'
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

    # Start from origin/main as it is now, or from local main if there is no remote.
    set -l start main
    if git -C $main remote get-url origin >/dev/null 2>&1
        if not git -C $main fetch --quiet origin
            echo 'Error: git fetch origin failed, so origin/main may be old. Nothing was created.' >&2
            return 1
        end
        set start origin/main
        set -l ahead (git -C $main rev-list --count origin/main..main)
        test "$ahead" -gt 0; and echo "Note: local main has $ahead commit(s) that are not on origin/main. The worktree does not have them."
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
