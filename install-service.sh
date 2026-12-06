#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
SERVICE_NAME="llama-router.service"
SERVICE_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/systemd/user"
SERVICE_FILE="$SERVICE_DIR/$SERVICE_NAME"

if [[ ! -x "$SCRIPT_DIR/llama-manager.sh" ]]; then
    echo "Erro: llama-manager.sh não encontrado ou sem permissão de execução em $SCRIPT_DIR" >&2
    exit 1
fi

if ! command -v systemctl >/dev/null 2>&1; then
    echo "Erro: systemctl não está disponível neste sistema." >&2
    exit 1
fi

mkdir -p "$SERVICE_DIR"
cat > "$SERVICE_FILE" <<UNIT
[Unit]
Description=llama.cpp Model Router
After=default.target

[Service]
Type=simple
WorkingDirectory=$SCRIPT_DIR
Environment=REASONING_EFFORT=medium
Environment=HF_HOME=/mnt/Models/.cache/huggingface
ExecStart=$SCRIPT_DIR/llama-manager.sh serve
Restart=on-failure
RestartSec=5
KillSignal=SIGINT
TimeoutStopSec=45

[Install]
WantedBy=default.target
UNIT

systemctl --user daemon-reload
systemctl --user enable --now "$SERVICE_NAME"

echo "Serviço instalado e iniciado: $SERVICE_NAME"
echo "Arquivo: $SERVICE_FILE"
echo "Status: systemctl --user status $SERVICE_NAME"
echo "Logs:   journalctl --user -u $SERVICE_NAME -f"
