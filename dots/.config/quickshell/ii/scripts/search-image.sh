#!/usr/bin/env bash
# Read the cropped PNG from stdin.
set -euo pipefail

search_url=${1:-}
if [[ -z $search_url || $search_url == 'https://lens.google.com/uploadbyurl?url=' ]]; then
    if python3 "${BASH_SOURCE[0]%/*}/lens-upload.py"; then
        exit 0
    fi
    notify-send "Google Lens" "Could not hand the selection to your browser."
    exit 1
fi

if ! image_url=$(curl -fsS --max-time 30 --form 'files[]=@-;filename=selection.png;type=image/png' \
    https://uguu.se/upload | jq -er '.files[0].url | select(startswith("https://")) | @uri'); then
    notify-send "Image search" "Could not upload the selection."
    exit 1
fi
xdg-open "$search_url$image_url"
