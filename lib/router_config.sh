#!/usr/bin/env bash

# Serialize the currently resolved preset as a llama.cpp router INI section.
write_router_config_section() {
    local i arg key
    printf '\n[%s]\n' "${MODEL_ALIAS:-$PRESET}"
    printf 'hf-repo = %s\n' "$HF_REPO"
    for ((i=0; i<${#COMMON_ARGS[@]}; i++)); do
        arg="${COMMON_ARGS[$i]}"
        case "$arg" in
            -m|-hf) ((i+=1)) ;;
            --alias|--host|--port|--parallel) ((i+=1)) ;;
            --no-mmproj) printf 'mmproj-auto = false\n' ;;
            --*)
                key="${arg#--}"
                if [[ "$key" == no-* ]]; then
                    printf '%s = false\n' "${key#no-}"
                elif (( i+1 < ${#COMMON_ARGS[@]} )) && [[ "${COMMON_ARGS[$((i+1))]}" != --* ]] && { [[ "${COMMON_ARGS[$((i+1))]}" != -* ]] || [[ "${COMMON_ARGS[$((i+1))]}" =~ ^-[0-9] ]]; }; then
                    printf '%s = %s\n' "$key" "${COMMON_ARGS[$((i+1))]}"
                    ((i+=1))
                else
                    printf '%s = true\n' "$key"
                fi
                ;;
            -*)
                case "$arg" in
                    -c) key="ctx-size" ;;
                    -ngl) key="n-gpu-layers" ;;
                    *) key="${arg#-}" ;;
                esac
                if (( i+1 < ${#COMMON_ARGS[@]} )); then
                    printf '%s = %s\n' "$key" "${COMMON_ARGS[$((i+1))]}"
                    ((i+=1))
                fi
                ;;
        esac
    done
}
