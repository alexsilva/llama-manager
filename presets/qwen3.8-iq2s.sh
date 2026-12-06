# Description: Qwen3.8 27B IQ2_S
        # GTX 1080 Ti 11 GB: keep the IQ2_S weights on CUDA but offload dense
        # FFNs and KV cache so 64k context stays practical on 11 GB.
        HF_REPO="bartowski/Qwen3.8-27B-GGUF:IQ2_S"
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
            --chat-template-file "$SCRIPT_DIR/templates/qwen3.8.jinja"
            --spec-type ngram-mod
            --reasoning-preserve
            --context-shift
            --cache-ram 2048
            --jinja
        )
