#!/usr/bin/env bash
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
source "$SCRIPT_DIR/.strix-venv/bin/activate"

if [ -f ~/.strix/cli-config.json ]; then
    eval "$(python3 -c "
import json
cfg = json.load(open('$HOME/.strix/cli-config.json'))['env']
for k, v in cfg.items():
    print(f'export {k}=\"{v}\"')
")"
fi

echo "Running Strix with $STRIX_LLM via $LLM_API_BASE"
echo ""
strix "$@"
