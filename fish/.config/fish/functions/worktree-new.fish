function worktree-new --argument-names name --description 'create .worktrees/<name> from main, on a branch of the same name'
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

    # Warnings only: the worktree starts from what is committed on local main.
    if git -C $main fetch --quiet origin
        set -l behind (git -C $main rev-list --count main..origin/main)
        test "$behind" -gt 0; and echo "Note: main is $behind commit(s) behind origin/main."
    end
    set -l planning (git -C $main status --short -- planning)
    test -n "$planning"; and echo 'Note: planning/ has uncommitted changes, which the worktree will not have.'

    git -C $main worktree add $dir -b $name main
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
