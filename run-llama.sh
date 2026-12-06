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

list_presets() {
    cat <<'LIST'
Presets disponíveis:
  ornith             Ornith 1.5 9B (GGUF local do Ollama)
  qwen3.8            Qwen3.8 27B Q4_K_M (agent/tool preset)
  qwen3.8-iq2s       Qwen3.8 27B IQ2_S (full GPU test)
  qwen4              Qwen4 35B-A3B UD-IQ2_XXS (2-bit, 11 GB GPU profile)
  inkling2mini       Inkling 2 Mini 26.4B MoE UD-Q2_K_XL (2-bit)
  omnicoder          Tesslate OmniCoder 9B Q4_K_M
  qwen35             Qwen3.5 9B Q4_K_M
  gemma4             Gemma4 12B (GGUF local do Ollama)
  gemma-superpowers  Gemma4 12B Superpowers v2.7 Q4_K_M
  granite42          IBM Granite 4.2 8B Q4_K_M
  gptoss20b          OpenAI GPT-OSS 20B MXFP4 (reasoning + tools)
  astra14            ASTRA 14B Thinking v1 Q4_K_M
  hermes4            Hermes 4 14B Q4_K_M
LIST
}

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

SOURCE=""
OLLAMA_MODEL=""
HF_REPO=""
MODEL_FILE=""
MMPROJ_FILE=""
PLE_FILE=""
MODEL_LABEL=""
MODEL_ALIAS=""
USE_MMPROJ=0
EXTRA_ARGS=()
EXTRA_ENV=()

case "$PRESET" in
    ornith)
        MODEL_ALIAS="${MODEL_ALIAS:-ornith-1.5-9b}"
        GPU_LAYERS="${GPU_LAYERS:-99}"
        SOURCE="ollama"
        OLLAMA_MODEL="ornith-1.5:9b"
        MODEL_LABEL="Ornith 1.5 9b"
        CTX_SIZE="${CTX_SIZE:-262144}"
        BATCH_SIZE="${BATCH_SIZE:-512}"
        UBATCH_SIZE="${UBATCH_SIZE:-128}"
        REASONING="${REASONING:-on}"
        REASONING_EFFORT="${REASONING_EFFORT:-max}"
        REASONING_BUDGET="${REASONING_BUDGET:-4096}"
        REASONING_BUDGET_MESSAGE="${REASONING_BUDGET_MESSAGE:-Stop reasoning now and proceed with the final answer or tool call.}"
        TEMPERATURE="${TEMPERATURE:-1.0}"
        TOP_P="${TOP_P:-0.95}"
        TOP_K="${TOP_K:-20}"
        MIN_P="${MIN_P:-0.0}"
        PRESENCE_PENALTY="${PRESENCE_PENALTY:-1.5}"
        REPEAT_PENALTY="${REPEAT_PENALTY:-1.0}"
        THREADS="${THREADS:-4}"
        USE_MMPROJ=1
        ;;
    qwen3.8)
        # GTX 1080 Ti 11 GB + i7-4790K/32 GB:
        # keep the expensive attention/DeltaNet path on CUDA and offload only
        # enough dense FFNs to make the 17 GB Q4_K_M practical.
        SOURCE="ollama"
        OLLAMA_MODEL="qwen3.8:27b-q4_K_M"
        MODEL_LABEL="Qwen3.8 27B Q4_K_M"
        MODEL_ALIAS="${MODEL_ALIAS:-qwen3.8-27b-q4-k-m}"
        GPU_LAYERS="${GPU_LAYERS:-auto}"
        CTX_SIZE="${CTX_SIZE:-32768}"
        BATCH_SIZE="${BATCH_SIZE:-512}"
        UBATCH_SIZE="${UBATCH_SIZE:-128}"
        THREADS="${THREADS:-8}"
        THREADS_BATCH="${THREADS_BATCH:-8}"
        N_CPU_FFN="${N_CPU_FFN:-}"
        REASONING="${REASONING:-on}"
        REASONING_EFFORT="${REASONING_EFFORT:-medium}"
        REASONING_BUDGET="${REASONING_BUDGET:--1}"
        TEMPERATURE="${TEMPERATURE:-1.0}"
        TOP_P="${TOP_P:-0.95}"
        TOP_K="${TOP_K:-20}"
        MIN_P="${MIN_P:-0.0}"
        PRESENCE_PENALTY="${PRESENCE_PENALTY:-0.0}"
        REPEAT_PENALTY="${REPEAT_PENALTY:-1.0}"
        SERVER_PARALLEL=1
        # Text/tool mode deliberately excludes the 460M vision projector.
        USE_MMPROJ=0
        EXTRA_ARGS+=(
            --verbosity 4
            --fit on
            --fit-target 128
            --split-mode none
            --cpu-range 0-7
            --cpu-strict 1
            --poll 100
            --cpu-range-batch 0-7
            --cpu-strict-batch 1
            --poll-batch 1
            --chat-template-file "$SCRIPT_DIR/qwen3.8-openai.jinja"
            --spec-type ngram-mod
            --reasoning-preserve
            --context-shift
            --cache-ram 2048
            --cache-prompt
            --cache-reuse 256
            --cache-idle-slots
            --jinja
        )
        ;;
    qwen3.8-iq2s)
        # GTX 1080 Ti 11 GB: keep the IQ2_S weights on CUDA but offload dense
        # FFNs and KV cache so 64k context stays practical on 11 GB.
        SOURCE="ollama"
        OLLAMA_MODEL="hf.co/bartowski/Qwen3.8-27B-GGUF:IQ2_S"
        MODEL_LABEL="Qwen3.8 27B IQ2_S"
        MODEL_ALIAS="${MODEL_ALIAS:-qwen3.8-27b-iq2-s}"
        GPU_LAYERS="${GPU_LAYERS:-auto}"
        CTX_SIZE="${CTX_SIZE:-65536}"
        BATCH_SIZE="${BATCH_SIZE:-512}"
        UBATCH_SIZE="${UBATCH_SIZE:-128}"
        THREADS="${THREADS:-8}"
        THREADS_BATCH="${THREADS_BATCH:-8}"
        N_CPU_FFN="${N_CPU_FFN:-}"
        REASONING="${REASONING:-on}"
        REASONING_EFFORT="${REASONING_EFFORT:-medium}"
        REASONING_BUDGET="${REASONING_BUDGET:-8192}"
        TEMPERATURE="${TEMPERATURE:-1.0}"
        TOP_P="${TOP_P:-0.95}"
        TOP_K="${TOP_K:-20}"
        MIN_P="${MIN_P:-0.5}"
        PRESENCE_PENALTY="${PRESENCE_PENALTY:-1.5}"
        REPEAT_PENALTY="${REPEAT_PENALTY:-1.0}"
        SERVER_PARALLEL=1
        USE_MMPROJ=0
        EXTRA_ARGS+=(
            --verbosity 4
            --fit on
            --fit-target 128
            --split-mode none
            --prio 0
            --cpu-range 0-7
            --cpu-strict 1
            --poll 100
            --cpu-range-batch 0-7
            --cpu-strict-batch 1
            --poll-batch 1
            --chat-template-file "$SCRIPT_DIR/qwen3.8-openai.jinja"
            --spec-type ngram-mod
            --reasoning-preserve
            --context-shift
            --cache-ram 2048
            --jinja
        )
        ;;
    qwen4)
        # Avoid hard-coding CUDA0: let llama.cpp auto-detect a usable backend.
        # Auto-place the model layers; keep the Engram tensor override on CPU.
        SOURCE="local"
        MODEL_FILE="${MODEL_FILE:-/mnt/Models/qwen4-35b-a3b-ud-iq2-xxs/UD-IQ2_XXS/Qwen4-35B-A3B-UD-IQ2_XXS-00001-of-00002.gguf}"
        PLE_FILE="${PLE_FILE:-/mnt/Models/qwen4-35b-a3b-ud-iq2-xxs/engram/Qwen4-35B-A3B-engram-IQ4_NL.gguf_file}"
        # Vision projector (mmproj). A SOURCE=local preset must point at the
        # file itself and pass --mmproj explicitly; unlike SOURCE=ollama it
        # cannot rely on parsing an Ollama Modelfile to discover the mmproj.
        MMPROJ_FILE="${MMPROJ_FILE:-/mnt/Models/qwen4-35b-a3b-ud-iq2-xxs/mmproj-F16.gguf}"
        MODEL_LABEL="Qwen4 35B-A3B UD-IQ2_XXS + Engram IQ4_NL"
        MODEL_ALIAS="${MODEL_ALIAS:-qwen4-35b-a3b-ud-iq2-xxs}"
        DEVICE="${QWEN4_DEVICE:-}"
        GPU_LAYERS="${QWEN4_GPU_LAYERS:-auto}"
        CTX_SIZE="${CTX_SIZE:-65536}"
        BATCH_SIZE="${BATCH_SIZE:-512}"
        UBATCH_SIZE="${UBATCH_SIZE:-128}"
        THREADS="${THREADS:-8}"
        THREADS_BATCH="${THREADS_BATCH:-8}"
        REASONING="${REASONING:-on}"
        REASONING_EFFORT="${REASONING_EFFORT:-medium}"
        REASONING_BUDGET="${REASONING_BUDGET:-8192}"
        TEMPERATURE="${TEMPERATURE:-1.0}"
        TOP_P="${TOP_P:-0.95}"
        TOP_K="${TOP_K:-20}"
        MIN_P="${MIN_P:-0.0}"
        PRESENCE_PENALTY="${PRESENCE_PENALTY:-0.0}"
        REPEAT_PENALTY="${REPEAT_PENALTY:-1.0}"
        SERVER_PARALLEL=1
        USE_MMPROJ=1
        EXTRA_ARGS+=(
            --verbosity 4
            --fit on
            --fit-target 128
            --split-mode none
            --prio 0
            --cpu-range 0-7
            --cpu-strict 1
            --poll 100
            --cpu-range-batch 0-7
            --cpu-strict-batch 1
            --poll-batch 1
            --chat-template-file "$SCRIPT_DIR/qwen3.8-openai.jinja"
            --spec-type ngram-mod
            --reasoning-preserve
            --context-shift
            --cache-ram 2048
            --jinja
        )
        ;;
    inkling2mini)
        # 11 GB VRAM profile: Unsloth UD-Q2_K_XL (9.14 GB).
        # Leave VRAM for KV cache/runtime; CPU RAM can absorb layers if needed.
        GPU_LAYERS="${GPU_LAYERS:-auto}"
        CTX_SIZE="${CTX_SIZE:-65536}"
        # Official llama.cpp must use Mainline_Support, not the root Unsloth layout.
        SOURCE="local"
        MODEL_FILE="${MODEL_FILE:-$HF_HOME/inkling2mini-mainline/Inkling-2-Mini-UD-Q2_K_XL.gguf}"
        # Vision projector (mmproj). A SOURCE=local preset must point at the
        # file itself and pass --mmproj explicitly; unlike SOURCE=ollama it
        # cannot rely on parsing an Ollama Modelfile to discover the mmproj.
        MMPROJ_FILE="${MMPROJ_FILE:-$HF_HOME/inkling2mini-mainline/mmproj-BF16.gguf}"
        MODEL_LABEL="Inkling 2 Mini 26.4B MoE UD-Q2_K_XL"
        MODEL_ALIAS="${MODEL_ALIAS:-inkling-2-mini-26.4b-ud-q2-k-xl}"
        BATCH_SIZE="${BATCH_SIZE:-256}"
        UBATCH_SIZE="${UBATCH_SIZE:-64}"
        THREADS="${THREADS:-4}"
        TEST_TOKENS="${TEST_TOKENS:-128}"
        REASONING="${REASONING:-on}"
        REASONING_EFFORT="${REASONING_EFFORT:-low}"
        REASONING_BUDGET="${REASONING_BUDGET:-8192}"
        TEMPERATURE="${TEMPERATURE:-0.9}"
        PRESENCE_PENALTY="${PRESENCE_PENALTY:-1.5}"
        REPEAT_PENALTY="${REPEAT_PENALTY:-1.0}"
        TOP_P="${TOP_P:-1.0}"
        TOP_K="${TOP_K:-0}"
        MIN_P="${MIN_P:-0.0}"
        USE_MMPROJ=1
        EXTRA_ARGS+=(--jinja --fit on --fit-target 512)
        ;;
    omnicoder)
        MODEL_ALIAS="${MODEL_ALIAS:-omnicoder-9b-q4-k-m}"
        GPU_LAYERS="${GPU_LAYERS:-99}"
        CTX_SIZE="${CTX_SIZE:-32768}"
        SOURCE="hf"
        HF_REPO="Tesslate/OmniCoder-9B-GGUF:Q4_K_M"
        MODEL_LABEL="OmniCoder 9B Q4_K_M"
        BATCH_SIZE="${BATCH_SIZE:-512}"
        UBATCH_SIZE="${UBATCH_SIZE:-128}"
        THREADS="${THREADS:-4}"
        # Use the validated OpenAI-compatible Qwen template; the embedded template rejects late system messages.
        EXTRA_ARGS+=(--chat-template-file "$SCRIPT_DIR/qwen3.8-openai.jinja" --jinja)
        ;;
    qwen35)
        MODEL_ALIAS="${MODEL_ALIAS:-qwen3.5-9b-q4-k-m}"
        GPU_LAYERS="${GPU_LAYERS:-99}"
        CTX_SIZE="${CTX_SIZE:-32768}"
        SOURCE="hf"
        HF_REPO="unsloth/Qwen3.5-9B-GGUF:Q4_K_M"
        MODEL_LABEL="Qwen3.5 9B Q4_K_M"
        BATCH_SIZE="${BATCH_SIZE:-512}"
        UBATCH_SIZE="${UBATCH_SIZE:-128}"
        THREADS="${THREADS:-4}"
        # Reuse the validated Qwen-compatible template to allow system messages in client history.
        EXTRA_ARGS+=(--chat-template-file "$SCRIPT_DIR/qwen3.8-openai.jinja" --jinja)
        ;;
    gemma4)
        MODEL_ALIAS="${MODEL_ALIAS:-gemma4-12b}"
        GPU_LAYERS="${GPU_LAYERS:-99}"
        CTX_SIZE="${CTX_SIZE:-65536}"
        SOURCE="ollama"
        OLLAMA_MODEL="gemma4:12b"
        MODEL_LABEL="Gemma4 12B"
        BATCH_SIZE="${BATCH_SIZE:-1024}"
        UBATCH_SIZE="${UBATCH_SIZE:-512}"
        REASONING="${REASONING:-on}"
        # Gemma 4 can loop indefinitely in its thought block; enforce a hard 6k-token budget.
        REASONING_BUDGET="${REASONING_BUDGET:-8192}"
        REASONING_BUDGET_MESSAGE="${REASONING_BUDGET_MESSAGE:-Stop reasoning now and proceed with the final answer or tool call.}"
        THREADS="${THREADS:-4}"
        TEMPERATURE="${TEMPERATURE:-0.6}"
        TOP_P="${TOP_P:-0.95}"
        TOP_K="${TOP_K:-20}"
        MIN_P="${MIN_P:-0.0}"
        PRESENCE_PENALTY="${PRESENCE_PENALTY}"
        REPEAT_PENALTY="${REPEAT_PENALTY:-1.08}"
        REPEAT_LAST_N="${REPEAT_LAST_N:-4096}"
        # Do not replay previous hidden reasoning traces in subsequent agent turns.
        EXTRA_ARGS+=(
            --no-reasoning-preserve 
            --chat-template-file "$SCRIPT_DIR/gemma4.jinja"
            --jinja
        )
        ;;
    gemma-superpowers)
        MODEL_ALIAS="${MODEL_ALIAS:-gemma4-12b-superpowers-v2.7-q4-k-m}"
        GPU_LAYERS="${GPU_LAYERS:-99}"
        CTX_SIZE="${CTX_SIZE:-32768}"
        SOURCE="hf"
        HF_REPO="CodeMonkey1/gemma-superpowers-gguf:Q4_K_M"
        MODEL_LABEL="Gemma4 12B Superpowers v2.7 Q4_K_M"
        BATCH_SIZE="${BATCH_SIZE:-1024}"
        UBATCH_SIZE="${UBATCH_SIZE:-256}"
        THREADS="${THREADS:-4}"
        ;;
    granite42)
        MODEL_ALIAS="${MODEL_ALIAS:-granite-4.2-8b-q4-k-m}"
        GPU_LAYERS="${GPU_LAYERS:-99}"
        # Official llama.cpp must use Mainline_Support, not the root Unsloth layout.
        SOURCE="local"
        MODEL_FILE="/mnt/Models/granite-4.2-8b-Q4_K_M.gguf"
        MODEL_LABEL="IBM Granite 4.2 8B Q4_K_M"
        CTX_SIZE="${CTX_SIZE:-131072}"
        BATCH_SIZE="${BATCH_SIZE:-512}"
        UBATCH_SIZE="${UBATCH_SIZE:-128}"
        THREADS="${THREADS:-4}"
        ;;
    gptoss20b)
        MODEL_ALIAS="${MODEL_ALIAS:-gpt-oss-20b-mxfp4}"
        # GPT-OSS uses Harmony and ships natively in MXFP4. Keep its embedded
        # chat template; llama.cpp Jinja handles native tool calls.
        # The 12.1 GB GGUF exceeds the 11 GB GTX 1080 Ti, so fit GPU layers
        # and context automatically, with the remaining weights on system RAM.
        GPU_LAYERS="${GPU_LAYERS:-auto}"
        CTX_SIZE="${CTX_SIZE:-8192}"
        SOURCE="hf"
        HF_REPO="ggml-org/gpt-oss-20b-GGUF:MXFP4"
        MODEL_LABEL="OpenAI GPT-OSS 20B MXFP4"
        BATCH_SIZE="${BATCH_SIZE:-256}"
        UBATCH_SIZE="${UBATCH_SIZE:-64}"
        THREADS="${THREADS:-4}"
        THREADS_BATCH="${THREADS_BATCH:-8}"
        if [[ -z "$CACHE_TYPE_K_WAS_SET" ]]; then CACHE_TYPE_K="q8_0"; fi
        if [[ -z "$CACHE_TYPE_V_WAS_SET" ]]; then CACHE_TYPE_V="q8_0"; fi
        REASONING="${REASONING:-on}"
        REASONING_EFFORT="${REASONING_EFFORT:-medium}"
        REASONING_BUDGET="${REASONING_BUDGET:--1}"
        TEMPERATURE="${TEMPERATURE:-1.0}"
        TOP_P="${TOP_P:-1.0}"
        EXTRA_ARGS+=(--fit on --fit-target 512 --jinja)
        ;;
    astra14)
        MODEL_ALIAS="${MODEL_ALIAS:-astra-14b-thinking-v1-q4-k-m}"
        GPU_LAYERS="${GPU_LAYERS:-99}"
        CTX_SIZE="${CTX_SIZE:-40960}"
        SOURCE="hf"
        HF_REPO="mradermacher/ASTRA-14B-Thinking-v1-GGUF:Q4_K_M"
        MODEL_LABEL="ASTRA 14B Thinking v1 Q4_K_M"
        BATCH_SIZE="${BATCH_SIZE:-512}"
        UBATCH_SIZE="${UBATCH_SIZE:-128}"
        REASONING="${REASONING:-on}"
        REASONING_EFFORT="${REASONING_EFFORT:-max}"
        REASONING_BUDGET="${REASONING_BUDGET:-4096}"
        REASONING_BUDGET_MESSAGE="${REASONING_BUDGET_MESSAGE:-Stop reasoning now and proceed with the final answer or tool call.}"
        TEMPERATURE="${TEMPERATURE:-0.6}"
        TOP_P="${TOP_P:-0.95}"
        TOP_K="${TOP_K:-20}"
        MIN_P="${MIN_P:-0.0}"
        PRESENCE_PENALTY="${PRESENCE_PENALTY:-1.5}"
        REPEAT_PENALTY="${REPEAT_PENALTY:-1.0}"
        THREADS="${THREADS:-4}"
        ;;
    hermes4)
        MODEL_ALIAS="${MODEL_ALIAS:-hermes-4-14b-q4-k-m}"
        GPU_LAYERS="${GPU_LAYERS:-99}"
        CTX_SIZE="${CTX_SIZE:-40960}"
        SOURCE="hf"
        HF_REPO="bartowski/NousResearch_Hermes-4-14B-GGUF:Q4_K_M"
        MODEL_LABEL="Hermes 4 14B Q4_K_M"
        BATCH_SIZE="${BATCH_SIZE:-512}"
        UBATCH_SIZE="${UBATCH_SIZE:-128}"
        REASONING="${REASONING:-on}"
        REASONING_EFFORT="${REASONING_EFFORT:-max}"
        REASONING_BUDGET="${REASONING_BUDGET:-4096}"
        REASONING_BUDGET_MESSAGE="${REASONING_BUDGET_MESSAGE:-Stop reasoning now and proceed with the final answer or tool call.}"
        TEMPERATURE="${TEMPERATURE:-0.6}"
        TOP_P="${TOP_P:-0.95}"
        TOP_K="${TOP_K:-20}"
        THREADS="${THREADS:-4}"
        ;;
    *)
        echo "Erro: preset desconhecido '$PRESET'." >&2
        list_presets >&2
        exit 2
        ;;
esac

# Preserve the previous default for presets that do not define their own
# reasoning budget.
REASONING_BUDGET="${REASONING_BUDGET:-3072}"
REASONING_EFFORT="${REASONING_EFFORT:-xhigh}"

if [[ $# -gt 0 ]]; then
    shift
fi

MODEL_ARGS=()
case "$SOURCE" in
    hf)
        if [[ "$USE_MMPROJ" == "1" ]]; then
            MODEL_ARGS=(-hf "$HF_REPO")
        else
            MODEL_ARGS=(-hf "$HF_REPO" --no-mmproj)
        fi
        ;;
    ollama)
        if ! command -v ollama >/dev/null 2>&1; then
            echo "Erro: ollama é necessário apenas para localizar o GGUF local de '$PRESET'." >&2
            exit 1
        fi
        mapfile -t OLLAMA_FILES < <(
            ollama show --modelfile "$OLLAMA_MODEL" |
                awk '$1 == "FROM" && $2 ~ /^\// { print $2 }'
        )
        MODEL_FILE="${OLLAMA_FILES[0]:-}"
        MMPROJ_FILE="${OLLAMA_FILES[1]:-}"
        if [[ -z "$MODEL_FILE" || ! -r "$MODEL_FILE" ]]; then
            echo "Erro: GGUF local de '$OLLAMA_MODEL' não encontrado." >&2
            exit 1
        fi
        MODEL_ARGS=(-m "$MODEL_FILE")
        if [[ "$USE_MMPROJ" == "1" && -n "$MMPROJ_FILE" ]]; then
            if [[ ! -r "$MMPROJ_FILE" ]]; then
                echo "Erro: projetor multimodal de '$OLLAMA_MODEL' não encontrado: $MMPROJ_FILE" >&2
                exit 1
            fi
            MODEL_ARGS+=(--mmproj "$MMPROJ_FILE")
        fi
        ;;
    local)
        if [[ "$MODE" != "download" ]]; then
            if [[ -z "$MODEL_FILE" || ! -r "$MODEL_FILE" ]]; then
                echo "Erro: GGUF local de '$PRESET' não encontrado: $MODEL_FILE. Execute '$0 download'." >&2
                exit 1
            fi
            MODEL_ARGS=(-m "$MODEL_FILE")
            if [[ "$USE_MMPROJ" == "1" ]]; then
                # A SOURCE=local preset cannot rely on auto-detection next to
                # the GGUF; pass the projector file explicitly, as the
                # SOURCE=ollama path does.
                if [[ -z "$MMPROJ_FILE" ]]; then
                    echo "Erro: USE_MMPROJ=1 mas MMPROJ_FILE não definido para '$PRESET'." >&2
                    echo "Execute '$0 download' ou defina MMPROJ_FILE antes do serve." >&2
                    exit 1
                fi
                if [[ ! -r "$MMPROJ_FILE" ]]; then
                    echo "Erro: projetor multimodal de '$PRESET' não encontrado: $MMPROJ_FILE" >&2
                    echo "Execute '$0 download' para baixá-lo." >&2
                    exit 1
                fi
                MODEL_ARGS+=(--mmproj "$MMPROJ_FILE")
            else
                MODEL_ARGS+=(--no-mmproj)
            fi
        fi
        ;;
    *)
        echo "Erro: fonte de modelo desconhecida '$SOURCE' para '$PRESET'." >&2
        exit 1
        ;;
esac

COMMON_ARGS=(
    "${MODEL_ARGS[@]}"
    -c "$CTX_SIZE"
    -ngl "$GPU_LAYERS"
    --prio -1
    --poll 0
    --cache-type-k "$CACHE_TYPE_K"
    --cache-type-v "$CACHE_TYPE_V"
    --batch-size "$BATCH_SIZE"
    --ubatch-size "$UBATCH_SIZE"
    --threads "$THREADS"
    --flash-attn "$FLASH_ATTN"
)

if [[ -n "$DEVICE" ]]; then COMMON_ARGS+=(--device "$DEVICE"); fi
if [[ -n "$THREADS_BATCH" ]]; then
    COMMON_ARGS+=(--threads-batch "$THREADS_BATCH")
fi
if [[ -n "$N_CPU_FFN" ]]; then
    COMMON_ARGS+=(--n-cpu-ffn "$N_CPU_FFN")
fi

if [[ -n "$REASONING" ]]; then
    COMMON_ARGS+=(--reasoning "$REASONING")
fi
if [[ -n "$REASONING_EFFORT" ]]; then
    COMMON_ARGS+=(--reasoning-effort "$REASONING_EFFORT")
fi
if [[ -n "$REASONING_BUDGET" ]]; then
    COMMON_ARGS+=(--reasoning-budget "$REASONING_BUDGET")
fi
if [[ -n "$REASONING_BUDGET_MESSAGE" ]]; then
    COMMON_ARGS+=(--reasoning-budget-message "$REASONING_BUDGET_MESSAGE")
fi
if [[ -n "$TEMPERATURE" ]]; then
    COMMON_ARGS+=(--temp "$TEMPERATURE")
fi
if [[ -n "$TOP_P" ]]; then
    COMMON_ARGS+=(--top-p "$TOP_P")
fi
if [[ -n "$TOP_K" ]]; then
    COMMON_ARGS+=(--top-k "$TOP_K")
fi
if [[ -n "$MIN_P" ]]; then
    COMMON_ARGS+=(--min-p "$MIN_P")
fi
if [[ -n "$PRESENCE_PENALTY" ]]; then
    COMMON_ARGS+=(--presence-penalty "$PRESENCE_PENALTY")
fi
if [[ -n "$REPEAT_PENALTY" ]]; then
    COMMON_ARGS+=(--repeat-penalty "$REPEAT_PENALTY")
fi
if [[ -n "$REPEAT_LAST_N" ]]; then
    COMMON_ARGS+=(--repeat-last-n "$REPEAT_LAST_N")
fi
COMMON_ARGS+=("${EXTRA_ARGS[@]}")
if [[ "$PRESET" == "granite42" ]]; then
    # On an 11 GB GTX 1080 Ti, keeping all model layers on GPU is faster than
    # moving layers/FFNs to the i7-4790. Preserve the native 131k context by
    # keeping the quantized KV cache in system RAM.
    COMMON_ARGS+=(--no-kv-offload)
fi

# Emit a Router INI model section from the resolved preset arguments.
if [[ "$MODE" == "router-config" ]]; then
    SECTION_NAME="${MODEL_ALIAS:-$PRESET}"
    printf '\n[%s]\n' "$SECTION_NAME"
    case "$SOURCE" in
        hf) printf 'hf-repo = %s\n' "$HF_REPO" ;;
        ollama|local) printf 'model = %s\n' "$MODEL_FILE" ;;
    esac
    for ((i=0; i<${#COMMON_ARGS[@]}; i++)); do
        arg="${COMMON_ARGS[$i]}"
        case "$arg" in
            -m|-hf) ((i+=1)); ;;
            --alias|--host|--port|--parallel) ((i+=1)); ;;
            --no-mmproj) printf "mmproj-auto = false\n" ;;
            --*)
                key="${arg#--}"
                if [[ "$key" == no-* ]]; then printf '%s = false\n' "${key#no-}"; else
                    if (( i+1 < ${#COMMON_ARGS[@]} )) && [[ "${COMMON_ARGS[$((i+1))]}" != --* ]] && ( [[ "${COMMON_ARGS[$((i+1))]}" != -* ]] || [[ "${COMMON_ARGS[$((i+1))]}" =~ ^-[0-9] ]] ); then
                        printf '%s = %s\n' "$key" "${COMMON_ARGS[$((i+1))]}"; ((i+=1))
                    else printf '%s = true\n' "$key"; fi
                fi
                ;;
            -*)
                case "$arg" in
                    -c) key="ctx-size" ;;
                    -ngl) key="n-gpu-layers" ;;
                    *) key="${arg#-}" ;;
                esac
                if (( i+1 < ${#COMMON_ARGS[@]} )); then printf '%s = %s\n' "$key" "${COMMON_ARGS[$((i+1))]}"; ((i+=1)); fi
                ;;
        esac
    done
    exit 0
fi

print_config() {
    echo "Preset       : $PRESET"
    echo "Model        : $MODEL_LABEL"
    case "$SOURCE" in
        hf) echo "HF repo      : $HF_REPO" ;;
        ollama)
            echo "Ollama model : $OLLAMA_MODEL"
            echo "GGUF         : $MODEL_FILE"
            if [[ "$USE_MMPROJ" == "1" && -n "$MMPROJ_FILE" ]]; then echo "MMProj       : $MMPROJ_FILE"; fi
            ;;
        local)
            echo "GGUF         : $MODEL_FILE"
            if [[ "$USE_MMPROJ" == "1" && -n "$MMPROJ_FILE" ]]; then echo "MMProj       : $MMPROJ_FILE"; fi
            ;;
    esac
    echo "Context      : $CTX_SIZE"
    echo "GPU layers   : $GPU_LAYERS"
    echo "KV cache     : $CACHE_TYPE_K/$CACHE_TYPE_V"
    echo "Batch        : $BATCH_SIZE/$UBATCH_SIZE"
    echo "Threads      : $THREADS"
    if [[ -n "$THREADS_BATCH" ]]; then echo "Threads batch: $THREADS_BATCH"; fi
    if [[ -n "$N_CPU_FFN" ]]; then echo "CPU FFNs     : $N_CPU_FFN"; fi
    echo "Flash attn   : $FLASH_ATTN"
    if [[ -n "$REASONING" ]]; then echo "Reasoning    : $REASONING"; fi
    if [[ -n "$REASONING_EFFORT" ]]; then echo "Reason effort: $REASONING_EFFORT"; fi
    if [[ -n "$REASONING_BUDGET" ]]; then echo "Reason budget: $REASONING_BUDGET tokens"; fi
    if [[ -n "$TEMPERATURE" ]]; then echo "Temperature  : $TEMPERATURE"; fi
    if [[ -n "$TOP_P" ]]; then echo "Top P        : $TOP_P"; fi
    if [[ -n "$TOP_K" ]]; then echo "Top K        : $TOP_K"; fi
    if [[ -n "$MIN_P" ]]; then echo "Min P        : $MIN_P"; fi
    if [[ -n "$PRESENCE_PENALTY" ]]; then echo "Presence pen.: $PRESENCE_PENALTY"; fi
    if [[ -n "$REPEAT_PENALTY" ]]; then echo "Repeat pen.  : $REPEAT_PENALTY"; fi
}

case "$MODE" in
    cli)
        print_config
        exec env "${EXTRA_ENV[@]}" HF_HOME="$HF_HOME" "$LLAMA_CLI" "${COMMON_ARGS[@]}" "$@"
        ;;
    serve)
        if [[ -z "$PRESET_WAS_SET" ]]; then
            ROUTER_INI="$SCRIPT_DIR/.router-models.ini"
            PRESETS=(ornith qwen3.8 qwen3.8-iq2s qwen4 inkling2mini omnicoder qwen35 gemma4 gemma-superpowers granite42 gptoss20b astra14 hermes4)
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
        if [[ "$PRESET" == "qwen4" ]]; then
            if ! command -v hf >/dev/null 2>&1; then
                echo "Erro: instale huggingface_hub para baixar o GGUF (comando hf)." >&2
                exit 1
            fi
            mkdir -p "$(dirname "$MODEL_FILE")" "$(dirname "$PLE_FILE")"
            hf download unsloth/Qwen4-35B-A3B-GGUF \
                UD-IQ2_XXS/Qwen4-35B-A3B-UD-IQ2_XXS-00001-of-00002.gguf \
                UD-IQ2_XXS/Qwen4-35B-A3B-UD-IQ2_XXS-00002-of-00002.gguf \
                engram/Qwen4-35B-A3B-engram-IQ4_NL.gguf_file \
                --local-dir /mnt/Models/qwen4-35b-a3b-ud-iq2-xxs
            echo "Qwen4 GGUF e Engram configurados."
            exit 0
        fi
        if [[ "$PRESET" == "inkling2mini" ]]; then
            if ! command -v hf >/dev/null 2>&1; then
                echo "Erro: instale huggingface_hub para baixar o GGUF Mainline (comando hf)." >&2
                exit 1
            fi
            mkdir -p "$(dirname "$MODEL_FILE")"
            HF_SNAPSHOT="$(HF_HOME="$HF_HOME" hf download unsloth/Inkling-2-Mini-GGUF --include 'Mainline_Support/Inkling-2-Mini-UD-Q2_K_XL.gguf_file' 'mmproj-BF16.gguf')"
            HF_MAINLINE_FILE="$HF_SNAPSHOT/Mainline_Support/Inkling-2-Mini-UD-Q2_K_XL.gguf_file"
            if [[ ! -r "$HF_MAINLINE_FILE" ]]; then
                echo "Erro: arquivo Mainline não foi baixado: $HF_MAINLINE_FILE" >&2
                exit 1
            fi
            ln -sfn "$HF_MAINLINE_FILE" "$MODEL_FILE"
            echo "GGUF Mainline configurado: $MODEL_FILE"
            HF_MMPROJ_FILE="$HF_SNAPSHOT/mmproj-BF16.gguf"
            if [[ -r "$HF_MMPROJ_FILE" ]]; then
                ln -sfn "$HF_MMPROJ_FILE" "$MMPROJ_FILE"
                echo "Projetor de visão configurado: $MMPROJ_FILE"
            else
                echo "Aviso: mmproj-BF16.gguf não baixado; visão desativada." >&2
            fi
            exit 0
        fi
        if [[ "$SOURCE" == "local" ]]; then
            echo "Preset '$PRESET' já usa GGUF local: $MODEL_FILE"
            exit 0
        fi
        if [[ "$SOURCE" == "ollama" ]]; then
            echo "Preset '$PRESET' já usa um GGUF local gerenciado pelo Ollama: $OLLAMA_MODEL"
            exit 0
        fi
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
