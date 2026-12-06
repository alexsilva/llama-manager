#!/usr/bin/env bash

# Build the shared llama.cpp CLI arguments from defaults and preset overrides.
build_common_args() {
    COMMON_ARGS=(
        "${MODEL_ARGS[@]}"
        -c "$CTX_SIZE"
        -ngl "$GPU_LAYERS"
        --prio -1
        --poll 0
        --cache-type-k "$CACHE_TYPE_K"
        --cache-type-v "$CACHE_TYPE_V"
        --batch-size "$BATCH_SIZE"
        --ubatch-size "$UBATCH_SIZE"
        --threads "$THREADS"
        --flash-attn "$FLASH_ATTN"
    )
    if [[ -n "$DEVICE" ]]; then COMMON_ARGS+=(--device "$DEVICE"); fi
    if [[ -n "$THREADS_BATCH" ]]; then COMMON_ARGS+=(--threads-batch "$THREADS_BATCH"); fi
    if [[ -n "$N_CPU_FFN" ]]; then COMMON_ARGS+=(--n-cpu-ffn "$N_CPU_FFN"); fi
    if [[ -n "$REASONING" ]]; then COMMON_ARGS+=(--reasoning "$REASONING"); fi
    if [[ -n "$REASONING_EFFORT" ]]; then COMMON_ARGS+=(--reasoning-effort "$REASONING_EFFORT"); fi
    if [[ -n "$REASONING_BUDGET" ]]; then COMMON_ARGS+=(--reasoning-budget "$REASONING_BUDGET"); fi
    if [[ -n "$REASONING_BUDGET_MESSAGE" ]]; then COMMON_ARGS+=(--reasoning-budget-message "$REASONING_BUDGET_MESSAGE"); fi
    if [[ -n "$TEMPERATURE" ]]; then COMMON_ARGS+=(--temp "$TEMPERATURE"); fi
    if [[ -n "$TOP_P" ]]; then COMMON_ARGS+=(--top-p "$TOP_P"); fi
    if [[ -n "$TOP_K" ]]; then COMMON_ARGS+=(--top-k "$TOP_K"); fi
    if [[ -n "$MIN_P" ]]; then COMMON_ARGS+=(--min-p "$MIN_P"); fi
    if [[ -n "$PRESENCE_PENALTY" ]]; then COMMON_ARGS+=(--presence-penalty "$PRESENCE_PENALTY"); fi
    if [[ -n "$REPEAT_PENALTY" ]]; then COMMON_ARGS+=(--repeat-penalty "$REPEAT_PENALTY"); fi
    if [[ -n "$REPEAT_LAST_N" ]]; then COMMON_ARGS+=(--repeat-last-n "$REPEAT_LAST_N"); fi
    COMMON_ARGS+=("${EXTRA_ARGS[@]}")
    if [[ "$PRESET" == "granite42" ]]; then COMMON_ARGS+=(--no-kv-offload); fi
}
