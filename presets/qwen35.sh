# Description: Qwen3.5 9B Q4_K_M
        MODEL_ALIAS="${MODEL_ALIAS:-qwen3.5-9b-q4-k-m}"
        GPU_LAYERS="${GPU_LAYERS:-99}"
        CTX_SIZE="${CTX_SIZE:-32768}"
        HF_REPO="unsloth/Qwen3.5-9B-GGUF:Q4_K_M"
        MODEL_LABEL="Qwen3.5 9B Q4_K_M"
        BATCH_SIZE="${BATCH_SIZE:-512}"
        UBATCH_SIZE="${UBATCH_SIZE:-128}"
        THREADS="${THREADS:-4}"
        # Reuse the validated Qwen-compatible template to allow system messages in client history.
        EXTRA_ARGS+=(--chat-template-file "$SCRIPT_DIR/templates/qwen3.5.jinja" --jinja)
