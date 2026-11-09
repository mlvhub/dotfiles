function cc-usage --description 'Token breakdown for one Claude Code session and each of its subagents'
    if test (count $argv) -ne 1
        echo "usage: cc-usage <session-id-prefix | path/to/session.jsonl>"
        return 1
    end

    set -l f $argv[1]
    if not test -f $f
        set -l matches ~/.claude/projects/*/$argv[1]*.jsonl
        if test (count $matches) -ne 1
            echo "expected exactly one session matching '$argv[1]', found "(count $matches)
            printf '  %s\n' $matches
            return 1
        end
        set f $matches[1]
    end

    set -l d (string replace -r '\.jsonl$' '' $f)/subagents
    echo "session: $f"
    echo

    for t in $f $d/agent-*.jsonl
        set -l who main-session
        set -l meta (string replace -r '\.jsonl$' '.meta.json' $t)
        if test -f $meta
            set who (jq -r '(.agentType // "?") + ": " + (.description // "?")' $meta)
        end
        # unique_by(.message.id): Claude Code writes the same usage figures on
        # several records per response; summing raw records overcounts ~2x.
        jq -rs --arg who "$who" '
          [.[] | select(.message.usage != null)] | unique_by(.message.id)
          | group_by(.message.model)[]
          | [ (map(.message.usage | (.input_tokens//0)+(.cache_creation_input_tokens//0)+(.cache_read_input_tokens//0)) | add),
              (map(.message.usage.cache_creation_input_tokens//0) | add),
              (map(.message.usage.cache_read_input_tokens//0) | add),
              (map(.message.usage.output_tokens//0) | add),
              length, .[0].message.model, (.[0].effort // "-"), $who ] | @tsv' $t
    end | sort -n | awk -F'\t' '
      BEGIN { print "context\tcache_create\tcache_read\toutput\tturns\tmodel\teffort\twho" }
      { print; c+=$1; cc+=$2; cr+=$3; o+=$4; n+=$5 }
      END { print c "\t" cc "\t" cr "\t" o "\t" n "\t\t\tTOTAL" }' | column -t -s (printf '\t')
end
