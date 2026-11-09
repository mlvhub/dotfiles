function gh-latest-release --description 'Print the tag name of a repository'"'"'s latest release'
    set -lx GH_HOST github.com
    if test (count $argv) -ne 1
        echo 'usage: gh-latest-release <owner/repo>' >&2
        return 1
    end
    gh release view --repo $argv[1] --json tagName --jq .tagName
end
