function gh-tag-at --description 'Print the tag on origin that points at a commit, optionally filtered by glob'
    if test (count $argv) -lt 1; or test (count $argv) -gt 2
        echo "usage: gh-tag-at <sha> [<glob>]   e.g. gh-tag-at abc1234 'canary-v*'" >&2
        return 1
    end

    set -l sha $argv[1]
    set -l refs (git ls-remote --tags origin)
    or return $status

    set -l tags
    for line in $refs
        set -l parts (string split \t -- $line)
        string match -q -- "$sha*" $parts[1]; or continue
        set -a tags (string replace -r '^refs/tags/' '' -- $parts[2] | string replace -r '\^\{\}$' '')
    end

    if test (count $argv) -eq 2
        set tags (string match -- $argv[2] $tags)
    end

    test (count $tags) -gt 0; and printf '%s\n' $tags | sort -u
    return 0
end
