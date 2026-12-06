#!/usr/bin/env bash
set -euo pipefail
PRESET_WAS_SET="${PRESET+x}"
PRESET="${PRESET:-ornith}"
MODE="${1:-cli}"
PORT="${PORT:-8080}"
HF_HOME="${HF_HOME:-/mnt/Models/.cache/huggingface}"
# Make the system CA bundle explicit for OpenSSL-backed HTTPS clients.
if [[ -r /etc/ssl/certs/ca-certificates.crt ]]; then
    export SSL_CERT_FILE="${SSL_CERT_FILE:-/etc/ssl/certs/ca-certificates.crt}"
fi
if [[ -d /etc/ssl/certs ]]; then
    export SSL_CERT_DIR="${SSL_CERT_DIR:-/etc/ssl/certs}"
fi
SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
CUDA_PREFIX="$SCRIPT_DIR/.llama-cuda"
TOOLS_DIR="$SCRIPT_DIR/.tools"
MICROMAMBA="$TOOLS_DIR/bin/micromamba"
LLAMA_CPP_SRC="$SCRIPT_DIR/.llama-cpp-src"
LLAMA_BUILD_DIR="$LLAMA_CPP_SRC/build"
LLAMA_BIN_DIR="${LLAMA_BIN_DIR:-$LLAMA_BUILD_DIR/bin}"
LLAMA_CLI="$LLAMA_BIN_DIR/llama-cli"
LLAMA_SERVER="$LLAMA_BIN_DIR/llama-server"
source "$SCRIPT_DIR/lib/repository.sh"
source "$SCRIPT_DIR/lib/build.sh"
source "$SCRIPT_DIR/lib/manager.sh"
source "$SCRIPT_DIR/lib/presets.sh"
source "$SCRIPT_DIR/lib/model_args.sh"
source "$SCRIPT_DIR/lib/llama_args.sh"
source "$SCRIPT_DIR/lib/router_config.sh"
source "$SCRIPT_DIR/lib/display.sh"
if dispatch_manager_command; then exit 0; elif [[ "$MODE" == "install" || "$MODE" == "update" || "$MODE" == "build" || "$MODE" == "status" || "$MODE" == "stop" || "$MODE" == "help" || "$MODE" == "-h" || "$MODE" == "--help" ]]; then exit 1; fi
if [[ "$MODE" == "list" ]]; then list_presets; exit 0; fi
export LD_LIBRARY_PATH="$LLAMA_BIN_DIR:$CUDA_PREFIX/lib:$CUDA_PREFIX/targets/x86_64-linux/lib${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
if [[ ! -x "$LLAMA_CLI" || ! -x "$LLAMA_SERVER" ]]; then echo "Erro: build CUDA não encontrada em $LLAMA_BIN_DIR. Execute '$0 install' ou '$0 build'." >&2; exit 1; fi
GPU_LAYERS="${GPU_LAYERS:-}"; DEVICE="${DEVICE:-CUDA0}"; CTX_SIZE="${CTX_SIZE:-}"; SERVER_PARALLEL="${SERVER_PARALLEL:-1}"
CACHE_TYPE_K_WAS_SET="${CACHE_TYPE_K+x}"; CACHE_TYPE_V_WAS_SET="${CACHE_TYPE_V+x}"
CACHE_TYPE_K="${CACHE_TYPE_K:-q4_0}"; CACHE_TYPE_V="${CACHE_TYPE_V:-q4_0}"; THREADS="${THREADS:-}"; FLASH_ATTN="${FLASH_ATTN:-on}"
BATCH_SIZE="${BATCH_SIZE:-}"; UBATCH_SIZE="${UBATCH_SIZE:-}"; REASONING="${REASONING:-}"; REASONING_EFFORT="${REASONING_EFFORT:-}"
REASONING_BUDGET="${REASONING_BUDGET:-}"; REASONING_BUDGET_MESSAGE="${REASONING_BUDGET_MESSAGE:-}"; TEMPERATURE="${TEMPERATURE:-}"
TOP_P="${TOP_P:-}"; TOP_K="${TOP_K:-}"; MIN_P="${MIN_P:-}"; PRESENCE_PENALTY="${PRESENCE_PENALTY:-}"
REPEAT_PENALTY="${REPEAT_PENALTY:-}"; REPEAT_LAST_N="${REPEAT_LAST_N:-}"; N_CPU_FFN="${N_CPU_FFN:-}"
TEST_TOKENS="${TEST_TOKENS:-16}"; THREADS_BATCH="${THREADS_BATCH:-}"
HF_REPO=""; HF_FILE=""; MODEL_LABEL=""; MODEL_ALIAS=""; USE_MMPROJ=0; EXTRA_ARGS=(); EXTRA_ENV=()
load_preset "$PRESET"
REASONING_BUDGET="${REASONING_BUDGET:-3072}"; REASONING_EFFORT="${REASONING_EFFORT:-xhigh}"
if [[ $# -gt 0 ]]; then shift; fi
build_model_args; build_common_args
if [[ "$MODE" == "router-config" ]]; then write_router_config_section; exit 0; fi
case "$MODE" in
  cli) print_config; exec env "${EXTRA_ENV[@]}" HF_HOME="$HF_HOME" "$LLAMA_CLI" "${COMMON_ARGS[@]}" "$@" ;;
  serve)
    if [[ -z "$PRESET_WAS_SET" ]]; then
      ROUTER_INI="$SCRIPT_DIR/.router-models.ini"; mapfile -t PRESETS < <(preset_names)
      { printf 'version = 1\n[*]\nmodels-max = 1\nmodels-autoload = true\n'; for p in "${PRESETS[@]}"; do PRESET="$p" "$0" router-config; done; } > "$ROUTER_INI"
      echo "Router preset file: $ROUTER_INI"; echo "Port         : $PORT"
      exec env "${EXTRA_ENV[@]}" HF_HOME="$HF_HOME" "$LLAMA_SERVER" --models-preset "$ROUTER_INI" --host 127.0.0.1 --port "$PORT" --models-max 1 --models-autoload "$@"
    fi
    print_config; echo "Port         : $PORT"; echo "Parallel     : $SERVER_PARALLEL"
    SERVER_ARGS=("${COMMON_ARGS[@]}" --parallel "$SERVER_PARALLEL" --host 127.0.0.1 --port "$PORT")
    [[ -z "$MODEL_ALIAS" ]] || SERVER_ARGS+=(--alias "$MODEL_ALIAS")
    exec env "${EXTRA_ENV[@]}" HF_HOME="$HF_HOME" "$LLAMA_SERVER" "${SERVER_ARGS[@]}" "$@"
    ;;
  test) print_config; exec env "${EXTRA_ENV[@]}" HF_HOME="$HF_HOME" "$LLAMA_CLI" "${COMMON_ARGS[@]}" --simple-io --single-turn --no-display-prompt -n "$TEST_TOKENS" -p 'Responda somente com: OK' "$@" ;;
  download) echo "Baixando $MODEL_LABEL via llama.cpp para HF_HOME=$HF_HOME"; exec env HF_HOME="$HF_HOME" "$LLAMA_CLI" "${MODEL_ARGS[@]}" -n 0 -c 512 -ngl 0 --simple-io --single-turn --no-display-prompt -p x ;;
  *) echo "Uso: PRESET=<nome> $0 [install|update|build|status|stop|serve|cli|test|download|list|help]" >&2; list_presets >&2; exit 2 ;;
esac
