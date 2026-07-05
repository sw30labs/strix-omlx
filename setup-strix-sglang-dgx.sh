#!/usr/bin/env bash
set -euo pipefail

# ============================================================
# Strix + SGLang Setup for NVIDIA DGX Spark
# ============================================================
# Connects Strix to a model served by SGLang on the DGX.
# SGLang exposes an OpenAI-compatible API, so Strix talks
# to it via LiteLLM's openai/ prefix.
# ============================================================

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"

echo ""
echo "=========================================="
echo "  Strix + SGLang Setup (DGX Spark)"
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
    echo "     Install with: sudo apt update && sudo apt install -y python3.12 python3.12-venv"
    exit 1
fi

if ! "$PYTHON" -m venv --help &>/dev/null; then
    echo "  ❌ python3-venv not installed."
    echo "     Install with: sudo apt install -y python3.12-venv"
    exit 1
fi

# Docker
if command -v docker &>/dev/null && docker info &>/dev/null 2>&1; then
    echo "  ✅ Docker: running"
else
    echo "  ❌ Docker not running."
    echo "     Start with: sudo systemctl start docker"
    exit 1
fi

# GPU info
if command -v nvidia-smi &>/dev/null; then
    GPU_NAME=$(nvidia-smi --query-gpu=name --format=csv,noheader 2>/dev/null | head -1)
    GPU_MEM=$(nvidia-smi --query-gpu=memory.total --format=csv,noheader 2>/dev/null | head -1)
    echo "  ✅ GPU: $GPU_NAME ($GPU_MEM)"
else
    echo "  ⚠️  nvidia-smi not found"
fi

echo ""

# --- 2. SGLang endpoint ---

echo "📡 SGLang server configuration"
echo ""
echo "  Enter the SGLang server URL."
echo "  If running locally on this machine: http://localhost:30000/v1"
echo "  If running on another host: http://<ip>:30000/v1"
echo ""

read -p "SGLang server URL [http://localhost:30000/v1]: " SGLANG_URL
SGLANG_URL="${SGLANG_URL:-http://localhost:30000/v1}"

# Strip trailing slash if present
SGLANG_URL="${SGLANG_URL%/}"

echo ""

# Check if SGLang is responding
echo "  Testing connection to $SGLANG_URL ..."
if curl -s "${SGLANG_URL}/models" &>/dev/null; then
    echo "  ✅ SGLang server is responding"
    echo ""
    echo "  Available models:"
    curl -s "${SGLANG_URL}/models" | "$PYTHON" -c "
import sys, json
try:
    data = json.load(sys.stdin)
    for m in data.get('data', []):
        print(f\"    - {m['id']}\")
except:
    print('    (could not parse model list)')
"
else
    echo "  ⚠️  SGLang not responding at $SGLANG_URL"
    echo "     Make sure your SGLang server is running, e.g.:"
    echo "     python3 -m sglang.launch_server --model-path openai/gpt-oss-120b --port 30000 --host 0.0.0.0"
    read -p "     Continue anyway? [y/N]: " CONTINUE
    if [[ ! "$CONTINUE" =~ ^[Yy] ]]; then
        exit 1
    fi
fi

echo ""

# --- 3. Model name ---

echo "Enter the model name as SGLang serves it."
echo "This is usually the --model-path you passed to sglang.launch_server."
echo ""

read -p "Model name [openai/gpt-oss-120b]: " MODEL_NAME
MODEL_NAME="${MODEL_NAME:-openai/gpt-oss-120b}"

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

# For LiteLLM, SGLang's OpenAI-compatible API uses the openai/ prefix
# The model name in STRIX_LLM should use openai/ prefix for LiteLLM routing
LITELLM_MODEL="openai/$MODEL_NAME"

echo "⚙️  Configuring Strix for SGLang..."
echo ""

export STRIX_LLM="$LITELLM_MODEL"
export LLM_API_BASE="$SGLANG_URL"
export LLM_API_KEY="dummy"

mkdir -p ~/.strix
cat > ~/.strix/cli-config.json <<EOF
{
  "env": {
    "STRIX_LLM": "$LITELLM_MODEL",
    "LLM_API_BASE": "$SGLANG_URL",
    "LLM_API_KEY": "dummy"
  }
}
EOF

echo "  STRIX_LLM=$LITELLM_MODEL"
echo "  LLM_API_BASE=$SGLANG_URL"
echo "  LLM_API_KEY=dummy (SGLang doesn't need a real key)"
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
echo "  ✅ Setup Complete! (DGX Spark + SGLang)"
echo "=========================================="
echo ""
echo "To run Strix against a target:"
echo ""
echo "  cd $SCRIPT_DIR"
echo "  ./run-strix.sh --target ./your-app-directory"
echo "  ./run-strix.sh --target https://github.com/org/repo"
echo "  ./run-strix.sh --target https://your-app.com"
echo ""
echo "Make sure SGLang is running before launching Strix:"
echo "  python3 -m sglang.launch_server --model-path $MODEL_NAME --port 30000 --host 0.0.0.0"
echo ""
