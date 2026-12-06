# Description: Gemma 4 12B Instruct Q4_K_M
        MODEL_ALIAS="${MODEL_ALIAS:-gemma4-12b}"
        GPU_LAYERS="${GPU_LAYERS:-99}"
        CTX_SIZE="${CTX_SIZE:-65536}"
        HF_REPO="axteam/gemma-4-12B-it-GGUF:Q4_K_M"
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
            --chat-template-file "$SCRIPT_DIR/templates/gemma4.jinja"
            --jinja
        )
