#!/usr/bin/env bash
set -eu
export ROBLOX_API_KEY=mock
export CONFIRM_PLACE=100637100693673
curl() {
    if [[ "$*" == *PATCH* ]]; then
        echo '{"path":"operations/test"}'
    else
        echo "$MOCK"
    fi
}
export -f curl
bash -c '[[ $(type -t curl) == function ]]'
export MOCK='{"done":true,"response":{"path":"assets/100637100693673","revisionId":"42","isPublished":true}}'
bash scripts/publish.sh
if CONFIRM_PLACE=42 bash scripts/publish.sh; then exit 1; fi
if MOCK='{"done":true,"error":{"code":3}}' bash scripts/publish.sh; then exit 1; fi
if MOCK='{"done":true,"response":{"isPublished":false}}' bash scripts/publish.sh; then exit 1; fi
echo 'Mock checks passed'
