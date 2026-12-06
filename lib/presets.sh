#!/usr/bin/env bash

# Preset discovery and loading. Add a new model by creating presets/<id>.sh
# and declaring a one-line Description header in that file.

preset_names() {
    local file
    for file in "$SCRIPT_DIR"/presets/*.sh; do
        [[ -f "$file" ]] || continue
        basename "${file%.sh}"
    done
}

list_presets() {
    local file name description
    printf 'Presets disponíveis:\n'
    while IFS= read -r name; do
        file="$SCRIPT_DIR/presets/$name.sh"
        description="$(sed -n 's/^# Description: //p' "$file" | head -n 1)"
        printf '  %-18s %s\n' "$name" "${description:-Sem descrição}"
    done < <(preset_names)
}

load_preset() {
    local name="$1" file
    file="$SCRIPT_DIR/presets/$name.sh"
    if [[ ! -r "$file" ]]; then
        echo "Erro: preset desconhecido '$name'." >&2
        list_presets >&2
        return 2
    fi
    # Presets are trusted shell configuration fragments from this repository.
    # shellcheck source=/dev/null
    source "$file"
}
