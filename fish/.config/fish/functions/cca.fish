function cca --argument-names dir --description 'Claude agents list for this folder (or: cca <folder>)'
    test -n "$dir"; or set dir $PWD
    claude agents --cwd (path resolve $dir)
end
