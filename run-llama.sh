#!/usr/bin/env bash
set -euo pipefail

# Local llama.cpp launcher for the local model test matrix.
#
# Examples:
#   PRESET=omnicoder ./run-llama.sh serve
#   PRESET=qwen35 ./run-llama.sh test
#   ./run-llama.sh update
#   ./run-llama.sh list

PRESET_WAS_SET="${PRESET+x}"
PRESET="${PRESET:-ornith}"
MODE="${1:-cli}"
PORT="${PORT:-8080}"
HF_HOME="${HF_HOME:-/mnt/Models/.cache/huggingface}"

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
CUDA_PREFIX="$SCRIPT_DIR/.llama-cuda"
MICROMAMBA="$SCRIPT_DIR/.tools/bin/micromamba"
LLAMA_CPP_SRC="$SCRIPT_DIR/.llama-cpp-src"
LLAMA_BUILD_DIR="$LLAMA_CPP_SRC/build-inkling"
LLAMA_BIN_DIR="${LLAMA_BIN_DIR:-$LLAMA_BUILD_DIR/bin}"
LLAMA_CLI="$LLAMA_BIN_DIR/llama-cli"
LLAMA_SERVER="$LLAMA_BIN_DIR/llama-server"
source "$SCRIPT_DIR/lib/presets.sh"
source "$SCRIPT_DIR/lib/model_args.sh"
source "$SCRIPT_DIR/lib/llama_args.sh"
source "$SCRIPT_DIR/lib/router_config.sh"
source "$SCRIPT_DIR/lib/display.sh"

if [[ "$MODE" == "update" ]]; then
    if [[ ! -d "$LLAMA_CPP_SRC/.git" || ! -x "$MICROMAMBA" ]]; then
        echo "Erro: código-fonte do llama.cpp ou Micromamba não encontrado." >&2
        exit 1
    fi
    CUDA_PACKAGES=(
        'cuda-nvcc=12.9.86'
        'cuda-cudart-dev=12.9.79'
        'libcublas-dev=12.9.2.10'
    )
    "$MICROMAMBA" install -y -p "$CUDA_PREFIX" -c conda-forge "${CUDA_PACKAGES[@]}"
    if [[ ! -f "$CUDA_PREFIX/targets/x86_64-linux/include/nvml.h" ]]; then
        echo "Erro: nvml.h ausente. Instale o pacote libnvidia-ml-dev." >&2
        exit 1
    fi
    echo "Atualizando llama.cpp oficial e compilando com CUDA 12.9..."
    if [[ "$(git -C "$LLAMA_CPP_SRC" rev-parse --is-shallow-repository)" == "true" ]]; then
        git -C "$LLAMA_CPP_SRC" fetch --unshallow origin
    fi
    git -C "$LLAMA_CPP_SRC" pull --ff-only
    CMAKE_ARGS=(
        -DCMAKE_BUILD_TYPE=Release
        -DCMAKE_CUDA_COMPILER="$CUDA_PREFIX/bin/nvcc"
        -DCUDAToolkit_ROOT="$CUDA_PREFIX"
        -DCMAKE_CUDA_ARCHITECTURES="${CUDA_ARCHITECTURES:-61}"
        -DGGML_CUDA=ON
        -DLLAMA_BUILD_TESTS=OFF
        -DLLAMA_BUILD_EXAMPLES=OFF
        -DLLAMA_BUILD_SERVER=ON
    )
    cmake -S "$LLAMA_CPP_SRC" -B "$LLAMA_BUILD_DIR" "${CMAKE_ARGS[@]}"
    BUILD_ARGS=(--config Release --parallel "${BUILD_JOBS:-8}" --target llama-cli llama-server)
    exec cmake --build "$LLAMA_BUILD_DIR" "${BUILD_ARGS[@]}"
fi

if [[ "$MODE" == "list" ]]; then
    list_presets
    exit 0
fi

export LD_LIBRARY_PATH="$LLAMA_BIN_DIR:$CUDA_PREFIX/lib:$CUDA_PREFIX/targets/x86_64-linux/lib${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
if [[ ! -x "$LLAMA_CLI" || ! -x "$LLAMA_SERVER" ]]; then
    echo "Erro: build CUDA do llama.cpp não encontrada em $LLAMA_BIN_DIR. Execute '$0 update'." >&2
    exit 1
fi

GPU_LAYERS="${GPU_LAYERS:-}"
DEVICE="${DEVICE:-CUDA0}"
CTX_SIZE="${CTX_SIZE:-}"
SERVER_PARALLEL="${SERVER_PARALLEL:-1}"
CACHE_TYPE_K_WAS_SET="${CACHE_TYPE_K+x}"
CACHE_TYPE_V_WAS_SET="${CACHE_TYPE_V+x}"
CACHE_TYPE_K="${CACHE_TYPE_K:-q4_0}"
CACHE_TYPE_V="${CACHE_TYPE_V:-q4_0}"
THREADS="${THREADS:-}"
FLASH_ATTN="${FLASH_ATTN:-on}"
BATCH_SIZE="${BATCH_SIZE:-}"
UBATCH_SIZE="${UBATCH_SIZE:-}"
REASONING="${REASONING:-}"
REASONING_EFFORT="${REASONING_EFFORT:-}"
REASONING_BUDGET="${REASONING_BUDGET:-}"
REASONING_BUDGET_MESSAGE="${REASONING_BUDGET_MESSAGE:-}"
TEMPERATURE="${TEMPERATURE:-}"
TOP_P="${TOP_P:-}"
TOP_K="${TOP_K:-}"
MIN_P="${MIN_P:-}"
PRESENCE_PENALTY="${PRESENCE_PENALTY:-}"
REPEAT_PENALTY="${REPEAT_PENALTY:-}"
REPEAT_LAST_N="${REPEAT_LAST_N:-}"
N_CPU_FFN="${N_CPU_FFN:-}"
TEST_TOKENS="${TEST_TOKENS:-16}"
THREADS_BATCH="${THREADS_BATCH:-}"

HF_REPO=""
HF_FILE=""
MODEL_LABEL=""
MODEL_ALIAS=""
USE_MMPROJ=0
EXTRA_ARGS=()
EXTRA_ENV=()

load_preset "$PRESET"
# Preserve the previous default for presets that do not define their own
# reasoning budget.
REASONING_BUDGET="${REASONING_BUDGET:-3072}"
REASONING_EFFORT="${REASONING_EFFORT:-xhigh}"

if [[ $# -gt 0 ]]; then
    shift
fi

build_model_args

build_common_args

if [[ "$MODE" == "router-config" ]]; then
    write_router_config_section
    exit 0
fi

case "$MODE" in
    cli)
        print_config
        exec env "${EXTRA_ENV[@]}" HF_HOME="$HF_HOME" "$LLAMA_CLI" "${COMMON_ARGS[@]}" "$@"
        ;;
    serve)
        if [[ -z "$PRESET_WAS_SET" ]]; then
            ROUTER_INI="$SCRIPT_DIR/.router-models.ini"
            mapfile -t PRESETS < <(preset_names)
            { printf 'version = 1\n[*]\nmodels-max = 1\nmodels-autoload = true\n';
              for p in "${PRESETS[@]}"; do PRESET="$p" "$0" router-config; done; } > "$ROUTER_INI"
            echo "Router preset file: $ROUTER_INI"
            echo "Port         : $PORT"
            exec env "${EXTRA_ENV[@]}" HF_HOME="$HF_HOME" "$LLAMA_SERVER" --models-preset "$ROUTER_INI" --host 127.0.0.1 --port "$PORT" --models-max 1 --models-autoload "$@"
        fi
        print_config
        echo "Port         : $PORT"
        echo "Parallel     : $SERVER_PARALLEL"
        SERVER_ARGS=(
            "${COMMON_ARGS[@]}"
            --parallel "$SERVER_PARALLEL"
            --host 127.0.0.1
            --port "$PORT"
        )
        if [[ -n "$MODEL_ALIAS" ]]; then
            SERVER_ARGS+=(--alias "$MODEL_ALIAS")
        fi
        exec env "${EXTRA_ENV[@]}" HF_HOME="$HF_HOME" "$LLAMA_SERVER" \
            "${SERVER_ARGS[@]}" "$@"
        ;;
    test)
        print_config
        exec env "${EXTRA_ENV[@]}" HF_HOME="$HF_HOME" "$LLAMA_CLI" \
            "${COMMON_ARGS[@]}" \
            --simple-io \
            --single-turn \
            --no-display-prompt \
            -n "$TEST_TOKENS" \
            -p 'Responda somente com: OK' \
            "$@"
        ;;
    download)
        echo "Baixando $MODEL_LABEL via llama.cpp para HF_HOME=$HF_HOME"
        exec env HF_HOME="$HF_HOME" "$LLAMA_CLI" \
            "${MODEL_ARGS[@]}" -n 0 -c 512 -ngl 0 \
            --simple-io --single-turn --no-display-prompt -p x
        ;;
    *)
        echo "Uso: PRESET=<nome> $0 [cli|serve|test|download|update|list] [args do llama.cpp]" >&2
        list_presets >&2
        exit 2
        ;;
esac
