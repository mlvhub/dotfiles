# Aliases / abbreviations — ported from legacy/zshrc (see legacy/SALVAGE.md).
# Common to host + container.

# Editor
alias v 'nvim'

# Git — abbreviations expand inline (append args, see the real command)
abbr -a ga   'git add'
abbr -a gb   'git branch'
abbr -a gc   'git commit'
abbr -a gco  'git checkout'
abbr -a gd   'git diff'
abbr -a gl   'git log'
abbr -a gs   'git status'
abbr -a gss  'git status --short'
abbr -a gfo  'git fetch origin'
abbr -a gplo 'git pull origin'
abbr -a gpso 'git push origin'
abbr -a gwl  'git worktree list'
abbr -a gwr  'git worktree remove'

# Files
abbr -a --set-cursor mvd 'mv ~/Downloads/%'

# SiriusXM
abbr -a --set-cursor sdel 'sde aws login -ad --workload=user-svcs --env=% --role=ElevatedEngineer'
abbr -a --set-cursor hotfix 'GH_HOST=ghe.siriusxm.com gh workflow run deploy-hot-fix.yaml -R user-services/% --ref main -f validate=false -f build=false -f stage=test -f region=all'

# Kubernetes
abbr -a k 'kubectl'

# Zellij (multiplexer)
abbr -a zjs  'zellij -s'                  # named session: zjs trading
abbr -a zja  'zellij attach'              # reattach:      zja trading
abbr -a zjl  'zellij ls'                  # list sessions
abbr -a zjk  'zellij kill-session'        # kill:          zjk trading
abbr -a zjka 'zellij kill-all-sessions'
abbr -a zjac 'zellij attach --create'     # attach or create
