#!/usr/bin/env bash
set -euo pipefail
place=100637100693673
# Ключ ограничивается игрой 10468394931 в Creator Dashboard.
[[ "${CONFIRM_PLACE:-}" == "$place" ]] || { echo "Place ID mismatch"; exit 1; }
: "${ROBLOX_API_KEY:?Missing GitHub secret ROBLOX_API_KEY}"
test -s CoinFarm.rbxlx
api=https://apis.roblox.com/assets/v1
request() {
    curl --silent --show-error --fail --max-time 60 -H "x-api-key: $ROBLOX_API_KEY" "$@"
}
payload=$(jq -cn --argjson id "$place" '{assetId:$id,assetType:"Place",published:true}')
path=$(request -X PATCH "$api/assets/$place" --form-string "request=$payload" \
    --form 'fileContent=@CoinFarm.rbxlx;type=application/xml' | jq -er '.path')
[[ "$path" =~ ^operations/[a-zA-Z0-9_-]+$ ]] || exit 1
for attempt in {1..60}; do
    result=$(request "$api/$path")
    if jq -e '.error' <<<"$result" >/dev/null; then
        echo "Roblox operation failed"; exit 1
    fi
    if jq -e '.done == true' <<<"$result" >/dev/null; then
        jq -er --arg asset "assets/$place" '.response | select(.path==$asset and .isPublished==true and .revisionId) | "Published revision " + (.revisionId|tostring)' <<<"$result"
        exit 0
    fi
    sleep 3
done
echo "Status unknown. Check version history before retrying."
exit 1
