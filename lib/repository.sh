#!/usr/bin/env bash

LLAMA_CPP_REPOSITORY="${LLAMA_CPP_REPOSITORY:-https://github.com/ggml-org/llama.cpp.git}"
LLAMA_CPP_BRANCH="${LLAMA_CPP_BRANCH:-master}"

ensure_llama_repository() {
    if [[ -d "$LLAMA_CPP_SRC/.git" ]]; then
        if [[ -f "$LLAMA_CPP_SRC/CMakeLists.txt" ]]; then
            return 0
        fi
        # Recover an interrupted/empty clone instead of treating its .git
        # directory as a complete source checkout.
        local entries
        entries="$(find "$LLAMA_CPP_SRC" -mindepth 1 -maxdepth 1 ! -name .git -print -quit 2>/dev/null)"
        if [[ -n "$entries" ]]; then
            echo "Erro: $LLAMA_CPP_SRC contém metadados Git, mas não contém o código-fonte do llama.cpp." >&2
            return 1
        fi
        echo "Recuperando checkout incompleto do llama.cpp..."
        git -C "$LLAMA_CPP_SRC" fetch --depth 1 origin "$LLAMA_CPP_BRANCH"
        git -C "$LLAMA_CPP_SRC" checkout -B "$LLAMA_CPP_BRANCH" FETCH_HEAD
        return 0
    fi
    if [[ -e "$LLAMA_CPP_SRC" && -n "$(find "$LLAMA_CPP_SRC" -mindepth 1 -maxdepth 1 -print -quit 2>/dev/null)" ]]; then
        echo "Erro: $LLAMA_CPP_SRC existe, mas não é um checkout Git válido." >&2
        return 1
    fi
    mkdir -p "$(dirname "$LLAMA_CPP_SRC")"
    echo "Clonando llama.cpp oficial: $LLAMA_CPP_REPOSITORY ($LLAMA_CPP_BRANCH)"
    git clone --branch "$LLAMA_CPP_BRANCH" --single-branch "$LLAMA_CPP_REPOSITORY" "$LLAMA_CPP_SRC"
}

update_llama_repository() {
    ensure_llama_repository
    if [[ -n "$(git -C "$LLAMA_CPP_SRC" status --porcelain)" ]]; then
        echo "Erro: o checkout do llama.cpp contém alterações locais. Preserve ou descarte-as antes do update." >&2
        return 1
    fi
    local branch
    branch="$(git -C "$LLAMA_CPP_SRC" branch --show-current)"
    if [[ "$branch" != "$LLAMA_CPP_BRANCH" ]]; then
        echo "Erro: branch local '$branch'; esperado '$LLAMA_CPP_BRANCH'." >&2
        return 1
    fi
    echo "Buscando atualizações de $LLAMA_CPP_REPOSITORY..."
    git -C "$LLAMA_CPP_SRC" fetch --prune origin
    git -C "$LLAMA_CPP_SRC" merge --ff-only "origin/$LLAMA_CPP_BRANCH"
}
