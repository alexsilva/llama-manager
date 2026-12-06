#!/usr/bin/env bash

print_config() {
    echo "Preset       : $PRESET"
    echo "Model        : $MODEL_LABEL"
    echo "HF repo      : $HF_REPO"
    if [[ -n "${HF_FILE:-}" ]]; then echo "HF file      : $HF_FILE"; fi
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
