function cc-sessions --description 'List recent Claude Code sessions: subagent count, time, id, project, commands run'
    set -l n 40
    test (count $argv) -gt 0; and set n $argv[1]
    for x in (ls -t ~/.claude/projects/*/*.jsonl | head -$n)
        set -l subs (string replace -r '\.jsonl$' '' $x)/subagents/agent-*.jsonl
        set -l cmds (grep -o '<command-name>/[A-Za-z0-9:_-]*' $x | string replace '<command-name>' '' | sort -u | string join ' ')
        printf '%3d  %s  %s  %-36s %s\n' \
            (count $subs) \
            (date -r $x '+%m-%d %H:%M') \
            (basename $x .jsonl | string sub -l 8) \
            (basename (dirname $x) | string replace -r '^-home-[^-]+-' '') \
            "$cmds"
    end
end
