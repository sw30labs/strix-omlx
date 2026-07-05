#!/usr/bin/env bash
set -euo pipefail

# ============================================================
# Strix + Ollama Setup
# ============================================================
# Connects Strix to a model served by Ollama.
# Ollama exposes an OpenAI-compatible API, so Strix talks
# to it via LiteLLM's openai/ prefix.
# ============================================================

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"

echo ""
echo "=========================================="
echo "  Strix + Ollama Setup"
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

# --- 2. Ollama endpoint ---

echo "📡 Ollama server configuration"
echo ""
echo "  Enter the Ollama server URL."
echo "  If running locally: http://localhost:11434/v1"
echo "  If running on another host: http://<ip>:11434/v1"
echo ""

read -p "Ollama server URL [http://localhost:11434/v1]: " OLLAMA_URL
OLLAMA_URL="${OLLAMA_URL:-http://localhost:11434/v1}"

# Strip trailing slash if present
OLLAMA_URL="${OLLAMA_URL%/}"

echo ""

# Check if Ollama is responding
echo "  Testing connection to $OLLAMA_URL ..."
if curl -s "${OLLAMA_URL}/models" &>/dev/null; then
    echo "  ✅ Ollama server is responding"
    echo ""
    echo "  Available models:"
    curl -s "${OLLAMA_URL}/models" | "$PYTHON" -c "
import sys, json
try:
    data = json.load(sys.stdin)
    for m in data.get('data', []):
        print(f\"    - {m['id']}\")
except:
    print('    (could not parse model list)')
"
else
    echo "  ⚠️  Ollama not responding at $OLLAMA_URL"
    echo "     Make sure your Ollama server is running, e.g.:"
    echo "     ollama run gpt-oss-120b"
    read -p "     Continue anyway? [y/N]: " CONTINUE
    if [[ ! "$CONTINUE" =~ ^[Yy] ]]; then
        exit 1
    fi
fi

echo ""

# --- 3. Model name ---

echo "Enter the model name as Ollama serves it."
echo "This is the name you used with 'ollama run' or 'ollama pull'."
echo ""

read -p "Model name [gpt-oss:120b]: " MODEL_NAME
MODEL_NAME="${MODEL_NAME:-gpt-oss:120b}"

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

# For LiteLLM, Ollama's OpenAI-compatible API uses the openai/ prefix
# The model name in STRIX_LLM should use ollama/ prefix for LiteLLM routing
LITELLM_MODEL="ollama/$MODEL_NAME"

echo "⚙️  Configuring Strix for Ollama..."
echo ""

export STRIX_LLM="$LITELLM_MODEL"
export LLM_API_BASE="$OLLAMA_URL"
export LLM_API_KEY="dummy"

mkdir -p ~/.strix
cat > ~/.strix/cli-config.json <<EOF
{
  "env": {
    "STRIX_LLM": "$LITELLM_MODEL",
    "LLM_API_BASE": "$OLLAMA_URL",
    "LLM_API_KEY": "dummy"
  }
}
EOF

echo "  STRIX_LLM=$LITELLM_MODEL"
echo "  LLM_API_BASE=$OLLAMA_URL"
echo "  LLM_API_KEY=dummy (Ollama doesn't need a real key)"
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
echo "  ✅ Setup Complete! (Ollama)"
echo "=========================================="
echo ""
echo "To run Strix against a target:"
echo ""
echo "  cd $SCRIPT_DIR"
echo "  ./run-strix.sh --target ./your-app-directory"
echo "  ./run-strix.sh --target https://github.com/org/repo"
echo "  ./run-strix.sh --target https://your-app.com"
echo ""
echo "Make sure Ollama is running before launching Strix:"
echo "  ollama run $MODEL_NAME"
echo ""
