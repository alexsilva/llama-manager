# Description: Gemma 4 12B Superpowers v2.7 Q4_K_M
        MODEL_ALIAS="${MODEL_ALIAS:-gemma4-12b-superpowers-v2.7-q4-k-m}"
        GPU_LAYERS="${GPU_LAYERS:-99}"
        CTX_SIZE="${CTX_SIZE:-32768}"
        HF_REPO="CodeMonkey1/gemma-superpowers-gguf:Q4_K_M"
        MODEL_LABEL="Gemma4 12B Superpowers v2.7 Q4_K_M"
        BATCH_SIZE="${BATCH_SIZE:-1024}"
        UBATCH_SIZE="${UBATCH_SIZE:-256}"
        THREADS="${THREADS:-4}"
