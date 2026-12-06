# Description: Qwen3.8 27B Q4_K_M (agent/tool)
        # GTX 1080 Ti 11 GB + i7-4790K/32 GB:
        # keep the expensive attention/DeltaNet path on CUDA and offload only
        # enough dense FFNs to make the 17 GB Q4_K_M practical.
        HF_REPO="bartowski/Qwen3.8-27B-GGUF:Q4_K_M"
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
            --chat-template-file "$SCRIPT_DIR/templates/qwen3.8.jinja"
            --spec-type ngram-mod
            --reasoning-preserve
            --context-shift
            --cache-ram 2048
            --cache-prompt
            --cache-reuse 256
            --cache-idle-slots
            --jinja
        )
