function apca --description 'GET an Alpaca paper API endpoint for the sotm or canary account'
    set -l usage 'usage: apca (sotm | canary) <endpoint>   e.g. apca canary /v2/positions'
    if test (count $argv) -ne 2
        echo $usage >&2
        return 1
    end

    set -l account $argv[1]
    set -l key_var
    set -l secret_var
    switch $account
        case sotm
            set key_var ALPACA_KEY_ID
            set secret_var ALPACA_SECRET_KEY
        case canary
            set key_var ALPACA_CANARY_KEY
            set secret_var ALPACA_CANARY_SECRET
        case '*'
            echo $usage >&2
            return 1
    end

    set -l endpoint $argv[2]
    if string match -q -- '*://*' $endpoint
        echo $usage >&2
        return 1
    end
    string match -q -- '/*' $endpoint; or set endpoint /$endpoint

    set -l envfile ~/personal/valquant-systems/cron-trading-systems/.env
    set -l dotenv_fn (functions --details dotenv)
    if not test -f "$dotenv_fn"
        echo 'apca: dotenv function not found' >&2
        return 1
    end

    echo $account
    fish --no-config -c '
        source $argv[1]
        dotenv $argv[2] >/dev/null; or exit 1
        if test -z "$$argv[3]"; or test -z "$$argv[4]"
            echo "apca: $argv[3] or $argv[4] missing from $argv[2]" >&2
            exit 1
        end
        printf "APCA-API-KEY-ID: %s\nAPCA-API-SECRET-KEY: %s\n" $$argv[3] $$argv[4] \
            | curl -sS --fail-with-body -X GET -H @- "https://paper-api.alpaca.markets$argv[5]"
    ' $dotenv_fn $envfile $key_var $secret_var $endpoint
    set -l rc $status
    echo
    return $rc
end
