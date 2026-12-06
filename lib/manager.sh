#!/usr/bin/env bash

manager_status() {
    echo "llama-manager"
    echo "Workspace    : $SCRIPT_DIR"
    echo "Fonte        : $LLAMA_CPP_SRC"
    if [[ -d "$LLAMA_CPP_SRC/.git" ]]; then
        echo "Branch       : $(git -C "$LLAMA_CPP_SRC" branch --show-current)"
        echo "Commit       : $(git -C "$LLAMA_CPP_SRC" log -1 --format='%h %cs %s')"
        if [[ -n "$(git -C "$LLAMA_CPP_SRC" status --porcelain)" ]]; then
            echo "Git status   : alterações locais"
        else
            echo "Git status   : limpo"
        fi
    else
        echo "Repositório  : não instalado"
    fi
    if [[ -x "$LLAMA_SERVER" && -x "$LLAMA_CLI" ]]; then
        echo "Build        : disponível ($LLAMA_BIN_DIR)"
    else
        echo "Build        : ausente"
    fi
    if command -v systemctl >/dev/null 2>&1 && systemctl --user is-active --quiet llama-router.service; then
        echo "Router       : ativo (systemd user)"
    else
        echo "Router       : não ativo via systemd user"
    fi
}

manager_stop() {
    if command -v systemctl >/dev/null 2>&1 && systemctl --user is-active --quiet llama-router.service; then
        systemctl --user stop llama-router.service
        echo "Serviço llama-router.service parado."
    else
        echo "O serviço llama-router.service não está ativo. Nenhum processo externo foi encerrado."
    fi
}

manager_help() {
    cat <<EOF
llama-manager — gerenciamento do ambiente llama.cpp

Gerenciamento:
  install       Clona o llama.cpp oficial e realiza a primeira compilação CUDA.
  update        Atualiza pelo Git (fast-forward) e recompila.
  build         Recompila o código-fonte local sem atualizar o Git.
  status        Mostra estado do repositório, build e serviço.
  stop          Para o serviço systemd do router, se estiver ativo.
  help          Mostra esta ajuda.

Execução:
  list          Lista presets disponíveis.
  serve         Inicia o router (sem PRESET) ou um servidor de preset.
  cli           Executa llama-cli com o preset selecionado.
  test          Teste rápido do preset.
  download      Baixa o modelo do Hugging Face.
  router-config Gera a seção INI do preset selecionado.

Exemplos:
  ./llama-manager.sh install
  ./llama-manager.sh update
  PRESET=inkling2mini ./llama-manager.sh test
  REASONING_EFFORT=medium ./llama-manager.sh serve
EOF
}

dispatch_manager_command() {
    case "$MODE" in
        install)
            ensure_llama_repository
            build_llama_cpp
            ;;
        update)
            update_llama_repository
            build_llama_cpp
            ;;
        build) build_llama_cpp ;;
        status) manager_status ;;
        stop) manager_stop ;;
        help|-h|--help) manager_help ;;
        *) return 1 ;;
    esac
}
