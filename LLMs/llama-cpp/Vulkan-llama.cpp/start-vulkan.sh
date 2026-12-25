#!/bin/bash
# Usage:
#   ./start-vulkan.sh          — default log verbosity (3 = info)
#   ./start-vulkan.sh -v       — verbosity 4 (trace)
#   ./start-vulkan.sh -d       — verbosity 5 (debug)
#   ./start-vulkan.sh -vv      — --log-verbose (all messages, ∞)
#   ./start-vulkan.sh -vvv     — --log-verbose (same as -vv)

# ── Parse CLI arguments ───────────────────────────────────────────────────────
_VERBOSITY_LEVEL=3
_LOG_VERBOSE=0

for _arg in "$@"; do
    case "$_arg" in
        -d)
            _VERBOSITY_LEVEL=5
            ;;
        -v*)
            _vcount=$(printf '%s' "$_arg" | tr -cd 'v' | wc -c)
            if [ "$_vcount" -ge 2 ]; then
                _LOG_VERBOSE=1
            else
                _VERBOSITY_LEVEL=4
            fi
            ;;
    esac
done

if [[ ! -f .env ]]; then
    cp -vf env-file.template .env
fi

echo "Updating .env file..."
sed -e "s|/home/dockeruser|${HOME}|g" -i .env

if grep -q '^WEBUI_SECRET_KEY=$' .env; then
    sed -i "s|^WEBUI_SECRET_KEY=$|WEBUI_SECRET_KEY=$(openssl rand -hex 32)|" .env
fi

set -a
source .env
set +a

# ── Set log verbosity flag (overrides anything from .env) ─────────────────────
if [ "$_LOG_VERBOSE" -eq 1 ]; then
    export LLAMA_LOG_VERBOSITY_FLAG="--log-verbose"
else
    export LLAMA_LOG_VERBOSITY_FLAG="--log-verbosity ${_VERBOSITY_LEVEL}"
fi

echo "Launching llama.cpp..."
echo "Model: ${LLAMA_ALIAS}"
echo "Models path: ${LLAMA_MODELS_LOCAL_DIR}"
echo "Cache path: ${LLAMA_CACHE_DIR}"
echo "Open-WebUI data path: ${WEBUI_DATA}"

mkdir -p "${LLAMA_MODELS_LOCAL_DIR}" "${LLAMA_CACHE_DIR}" "${WEBUI_DATA}"

echo "Starting Open-WebUI on http://${WEBUI_HOST_IP}:${WEBUI_HOST_PORT}..."

docker compose -f docker-compose-vulkan.yml down
# container name is shared between the backend variants
docker rm llama-open-webui 2>/dev/null || true

docker compose -f docker-compose-vulkan.yml up
