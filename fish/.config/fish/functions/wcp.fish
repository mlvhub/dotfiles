function wcp --description 'Copy the newest review log, a feature doc by number, or a file to the clipboard'
    if test (count $argv) -gt 1
        echo 'usage: wcp [<feature-number> | <path>]   (default: newest quality_reports/session_logs/review-*.md)' >&2
        return 1
    end

    set -l file
    if test (count $argv) -eq 0
        set -l logs quality_reports/session_logs/review-*.md
        if test (count $logs) -eq 0
            echo 'wcp: no quality_reports/session_logs/review-*.md here' >&2
            return 1
        end
        set file (ls -t $logs | head -n 1)
    else if string match -qr '^[0-9]+$' -- $argv[1]
        set -l num (printf '%04d' (math $argv[1]))
        set -l matches docs/features/$num-*.md
        if test (count $matches) -eq 0
            echo "wcp: no docs/features/$num-*.md" >&2
            return 1
        else if test (count $matches) -gt 1
            echo "wcp: several docs/features/$num-*.md:" >&2
            printf '  %s\n' $matches >&2
            return 1
        end
        set file $matches[1]
    else
        set file $argv[1]
        if not test -f $file
            echo "wcp: $file is not a file" >&2
            return 1
        end
    end

    wl-copy <$file; or return $status
    echo "wcp: copied $file"
end
