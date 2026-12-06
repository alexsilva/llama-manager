# Description: OpenAI GPT-OSS 20B MXFP4 (reasoning + tools)
        MODEL_ALIAS="${MODEL_ALIAS:-gpt-oss-20b-mxfp4}"
        # GPT-OSS uses Harmony and ships natively in MXFP4. Keep its embedded
        # chat template; llama.cpp Jinja handles native tool calls.
        # The 12.1 GB GGUF exceeds the 11 GB GTX 1080 Ti, so fit GPU layers
        # and context automatically, with the remaining weights on system RAM.
        GPU_LAYERS="${GPU_LAYERS:-auto}"
        CTX_SIZE="${CTX_SIZE:-32768}"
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
