#!/usr/bin/env bash

# Hugging Face is the only supported model source.
build_model_args() {
    if [[ -z "${HF_REPO:-}" ]]; then
        echo "Erro: preset '$PRESET' precisa declarar HF_REPO." >&2
        return 1
    fi
    MODEL_ARGS=(-hf "$HF_REPO")
    if [[ -n "${HF_FILE:-}" ]]; then MODEL_ARGS+=(--hf-file "$HF_FILE"); fi
    if [[ "${USE_MMPROJ:-0}" != "1" ]]; then MODEL_ARGS+=(--no-mmproj); fi
}
