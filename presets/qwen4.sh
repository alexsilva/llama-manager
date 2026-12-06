# Description: Qwen4 35B-A3B UD-IQ2_XXS
        # Avoid hard-coding CUDA0: let llama.cpp auto-detect a usable backend.
        # Auto-place model layers to fit the 11 GB GPU profile.
        HF_REPO="unsloth/Qwen4-35B-A3B-GGUF:UD-IQ2_XXS"
        MODEL_LABEL="Qwen4 35B-A3B UD-IQ2_XXS"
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
            --chat-template-file "$SCRIPT_DIR/templates/qwen4.jinja"
            --spec-type ngram-mod
            --reasoning-preserve
            --context-shift
            --cache-ram 2048
            --jinja
        )
