# Description: Tesslate OmniCoder 9B Q4_K_M
        MODEL_ALIAS="${MODEL_ALIAS:-omnicoder-9b-q4-k-m}"
        GPU_LAYERS="${GPU_LAYERS:-99}"
        CTX_SIZE="${CTX_SIZE:-32768}"
        HF_REPO="Tesslate/OmniCoder-9B-GGUF:Q4_K_M"
        MODEL_LABEL="OmniCoder 9B Q4_K_M"
        BATCH_SIZE="${BATCH_SIZE:-512}"
        UBATCH_SIZE="${UBATCH_SIZE:-128}"
        THREADS="${THREADS:-4}"
        # Use the validated OpenAI-compatible Qwen template; the embedded template rejects late system messages.
        EXTRA_ARGS+=(--chat-template-file "$SCRIPT_DIR/templates/omnicoder.jinja" --jinja)
