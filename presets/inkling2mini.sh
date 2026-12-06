# Description: Inkling 2 Mini 26.4B MoE UD-Q2_K_XL
        # 11 GB VRAM profile: Unsloth UD-Q2_K_XL (9.14 GB).
        # Leave VRAM for KV cache/runtime; CPU RAM can absorb layers if needed.
        GPU_LAYERS="${GPU_LAYERS:-auto}"
        CTX_SIZE="${CTX_SIZE:-65536}"
        HF_REPO="unsloth/Inkling-2-Mini-GGUF"
        HF_FILE="Mainline_Support/Inkling-2-Mini-UD-Q2_K_XL.gguf_file"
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
