#!/usr/bin/env bash
set -euo pipefail

# ============================================================
# Strix + OMLX Setup (local MLX server, Apple Silicon)
# ============================================================
# Connects Strix to a model served by OMLX, a local
# OpenAI-compatible MLX inference server with an admin
# dashboard at http://127.0.0.1:8000/admin/dashboard.
#
# OMLX exposes an OpenAI-compatible API, so Strix talks to it
# via LiteLLM's openai/ prefix (same routing as the SGLang
# path). OMLX loads models on demand, so the first request can
# be slow for large models.
# ============================================================

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"

echo ""
echo "=========================================="
echo "  Strix + OMLX Setup (local MLX)"
echo "=========================================="
echo ""

# --- 1. Check prerequisites ---

echo "📋 Checking prerequisites..."
echo ""

# Python 3.12+
PYTHON=""
for cmd in python3.14 python3.13 python3.12 python3; do
    if command -v "$cmd" &>/dev/null; then
        ver=$("$cmd" -c "import sys; print(f'{sys.version_info.major}.{sys.version_info.minor}')")
        major=$(echo "$ver" | cut -d. -f1)
        minor=$(echo "$ver" | cut -d. -f2)
        if [ "$major" -ge 3 ] && [ "$minor" -ge 12 ]; then
            PYTHON="$cmd"
            echo "  ✅ Python: $($cmd --version)"
            break
        fi
    fi
done
if [ -z "$PYTHON" ]; then
    echo "  ❌ Python 3.12+ not found."
    echo "     Install with: brew install python@3.12"
    exit 1
fi

if ! "$PYTHON" -m venv --help &>/dev/null; then
    echo "  ❌ python venv module not available."
    echo "     Reinstall Python with: brew install python@3.12"
    exit 1
fi

# Docker (Strix runs its agent in a sandbox container)
if command -v docker &>/dev/null && docker info &>/dev/null 2>&1; then
    echo "  ✅ Docker: running"
else
    echo "  ❌ Docker not running."
    echo "     Start Docker Desktop (or: open -a Docker) and re-run."
    exit 1
fi

# Apple Silicon / chip info (MLX runs on the Apple GPU)
if [ "$(uname -s)" = "Darwin" ]; then
    CHIP=$(sysctl -n machdep.cpu.brand_string 2>/dev/null || echo "unknown")
    MEM_GB=$(( $(sysctl -n hw.memsize 2>/dev/null || echo 0) / 1024 / 1024 / 1024 ))
    echo "  ✅ Host: $CHIP (${MEM_GB} GB unified memory)"
else
    echo "  ⚠️  Not macOS — OMLX/MLX is intended for Apple Silicon."
fi

echo ""

# --- 2. OMLX endpoint ---

echo "📡 OMLX server configuration"
echo ""
echo "  Enter the OMLX server URL (its OpenAI-compatible /v1 endpoint)."
echo "  Default (local): http://127.0.0.1:8000/v1"
echo "  Admin dashboard: http://127.0.0.1:8000/admin/dashboard"
echo ""

read -p "OMLX server URL [http://127.0.0.1:8000/v1]: " OMLX_URL
OMLX_URL="${OMLX_URL:-http://127.0.0.1:8000/v1}"

# Strip trailing slash if present
OMLX_URL="${OMLX_URL%/}"

echo ""

# OMLX uses a local dev API key (default: test)
read -p "OMLX API key [test]: " OMLX_API_KEY
OMLX_API_KEY="${OMLX_API_KEY:-test}"

echo ""

# Check if OMLX is responding (OMLX requires a Bearer auth header)
echo "  Testing connection to $OMLX_URL ..."
if curl -s -H "Authorization: Bearer $OMLX_API_KEY" "${OMLX_URL}/models" &>/dev/null; then
    echo "  ✅ OMLX server is responding"
    echo ""
    echo "  Available models:"
    curl -s -H "Authorization: Bearer $OMLX_API_KEY" "${OMLX_URL}/models" | "$PYTHON" -c "
import sys, json
try:
    data = json.load(sys.stdin)
    for m in data.get('data', []):
        print(f\"    - {m['id']}\")
except Exception:
    print('    (could not parse model list)')
"
else
    echo "  ⚠️  OMLX not responding at $OMLX_URL"
    echo "     Make sure your OMLX server is running and check the dashboard:"
    echo "     ${OMLX_URL%/v1}/admin/dashboard"
    read -p "     Continue anyway? [y/N]: " CONTINUE
    if [[ ! "$CONTINUE" =~ ^[Yy] ]]; then
        exit 1
    fi
fi

echo ""

# --- 3. Model name ---

echo "Enter the model name exactly as OMLX serves it."
echo "This must be one of the model ids listed above (GET \${OMLX_URL}/models)."
echo ""

read -p "Model name [MiniMax-M2.7-ultra-uncensored-heretic-oQ4-MLX]: " MODEL_NAME
MODEL_NAME="${MODEL_NAME:-MiniMax-M2.7-ultra-uncensored-heretic-oQ4-MLX}"

echo ""

# --- 4. Install Strix ---

echo "📥 Installing Strix..."
echo ""

VENV_DIR="$SCRIPT_DIR/.strix-venv"
if [ ! -d "$VENV_DIR" ]; then
    "$PYTHON" -m venv "$VENV_DIR"
    echo "  Created virtual environment at $VENV_DIR"
fi

source "$VENV_DIR/bin/activate"

pip install --upgrade pip -q
pip install strix-agent -q

echo "  ✅ Strix installed: $(strix --version 2>/dev/null || echo 'installed')"
echo ""

# --- 5. Configure ---

# OMLX is OpenAI-compatible, so LiteLLM routes to it with the openai/ prefix.
LITELLM_MODEL="openai/$MODEL_NAME"

echo "⚙️  Configuring Strix for OMLX..."
echo ""

export STRIX_LLM="$LITELLM_MODEL"
export LLM_API_BASE="$OMLX_URL"
export LLM_API_KEY="$OMLX_API_KEY"

mkdir -p ~/.strix
cat > ~/.strix/cli-config.json <<EOF
{
  "env": {
    "STRIX_LLM": "$LITELLM_MODEL",
    "LLM_API_BASE": "$OMLX_URL",
    "LLM_API_KEY": "$OMLX_API_KEY"
  }
}
EOF

echo "  STRIX_LLM=$LITELLM_MODEL"
echo "  LLM_API_BASE=$OMLX_URL"
echo "  LLM_API_KEY=$OMLX_API_KEY (OMLX local dev key)"
echo "  Config saved to ~/.strix/cli-config.json"
echo ""

# --- 6. Create convenience run script ---

cat > "$SCRIPT_DIR/run-strix.sh" <<'RUNEOF'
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
RUNEOF
chmod +x "$SCRIPT_DIR/run-strix.sh"

echo ""
echo "=========================================="
echo "  ✅ Setup Complete! (OMLX / local MLX)"
echo "=========================================="
echo ""
echo "To run Strix against a target:"
echo ""
echo "  cd $SCRIPT_DIR"
echo "  ./run-strix.sh --target ./your-app-directory"
echo "  ./run-strix.sh --target https://github.com/org/repo"
echo "  ./run-strix.sh --target https://your-app.com"
echo ""
echo "Make sure OMLX is running before launching Strix."
echo "OMLX loads models on demand, so the FIRST request to"
echo "  $MODEL_NAME"
echo "may be slow while the model loads. Watch progress at:"
echo "  ${OMLX_URL%/v1}/admin/dashboard"
echo ""
