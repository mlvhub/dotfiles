function cmds --argument-names word --description 'list my own functions and abbreviations (or: cmds <word> to search)'
    set -l lines

    # Functions tracked in the dotfiles, so plugin functions stay out.
    for file in (git -C ~/personal/dotfiles ls-files -- fish/.config/fish/functions)
        set -l name (path change-extension '' (path basename $file))
        set -l about (functions --details --verbose $name 2>/dev/null)[5]
        test "$about" = n/a; and set about ''
        test -n "$about"; or set about '(no description)'
        set -a lines (printf '%-20s %s' $name $about)
    end

    for line in (abbr --show)
        set -l parts (string match -r -- '^abbr -a (?:.*? )?-- (\S+) (.*)$' $line)
        test (count $parts) -eq 3; or continue
        set -a lines (printf '%-20s = %s' $parts[2] (string unescape -- $parts[3]))
    end

    if test -n "$word"
        string match -i -- "*$word*" $lines
    else
        printf '%s\n' $lines
    end
end
