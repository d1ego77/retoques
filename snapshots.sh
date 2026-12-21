#!/bin/bash
# Snapshots del sistema (/) con snapper antes y después de cada transacción de dnf
# (install, update/upgrade, remove...). Solo si / es btrfs (lo normal en Fedora).
# Uso:
#   ./snapshots.sh              instala snapper + Btrfs Assistant y lo deja configurado
#   ./snapshots.sh --comprobar  no cambia nada: dice qué está listo y qué falta
#   ./snapshots.sh --quitar     deja de hacer snapshots con dnf y apaga la limpieza automática
#                               (no borra los snapshots que ya hay ni desinstala nada)
# Pide sudo solo cuando hace falta (también se puede ejecutar con sudo).
#
# Qué configura:
#   - Paquetes: snapper, btrfs-assistant, libdnf5-plugin-actions
#   - Config "root" de snapper sobre /
#   - /etc/dnf/libdnf5-plugins/actions.d/snapper.actions: snapshot "pre" antes y "post" después
#     de cada transacción; la descripción es el comando ejecutado (p. ej. "dnf install vlc")
#   - snapper-cleanup.timer: cada hora borra los más viejos que pasan de NUMBER_LIMIT
# No activa snapper-timeline.timer (snapshots cada hora). /home no tiene snapshots.

SUDO=sudo
(( EUID == 0 )) && SUDO=

PAQUETES=(snapper btrfs-assistant libdnf5-plugin-actions)
ACCION=/etc/dnf/libdnf5-plugins/actions.d/snapper.actions
TIMER=snapper-cleanup.timer
# Contenido de ACCION (formato del plugin actions de dnf5; las \ escapan espacios)
ACCION_TEXTO=$(cat <<'EOF'
# Toma un snapshot previo y guarda su número de ID
pre_transaction::::/usr/bin/sh -c echo\ "tmp.snapper_pre_number=$(snapper\ -c\ root\ create\ -t\ pre\ -p\ -c\ number\ -d\ "$(ps\ -o\ args=\ -p\ ${pid})")"

# Toma un snapshot posterior enlazado al previo
post_transaction::::/usr/bin/sh -c [\ -n\ "${tmp.snapper_pre_number}"\ ]\ &&\ snapper\ -c\ root\ create\ -t\ post\ --pre-number\ "${tmp.snapper_pre_number}"\ -c\ number\ -d\ "$(ps\ -o\ args=\ -p\ ${pid})"
EOF
)

FALLOS=()
fallo() { FALLOS+=("$1"); echo "  ✗ $1"; }

instalado() { rpm -q "$1" >/dev/null 2>&1; }
raiz_btrfs() { [[ $(findmnt -no FSTYPE /) == btrfs ]]; }
config_root() { snapper --csvout list-configs 2>/dev/null | cut -d, -f1 | grep -qx root; }
accion_al_dia() { [[ "$(cat "$ACCION" 2>/dev/null)" == "$ACCION_TEXTO" ]]; }
timer_activo() { systemctl is-enabled --quiet $TIMER 2>/dev/null && systemctl is-active --quiet $TIMER; }

terminar() {
    if (( ${#FALLOS[@]} )); then
        echo; echo "Terminado con ${#FALLOS[@]} problema(s):"; printf '  - %s\n' "${FALLOS[@]}"; exit 1
    fi
    echo "${1:-Listo.}"
    exit 0
}

configurar() {
    local p faltan=() tmp
    if ! raiz_btrfs; then
        echo "/ no es btrfs ($(findmnt -no FSTYPE /)): snapper no puede hacer snapshots aquí."
        exit 1
    fi
    for p in "${PAQUETES[@]}"; do
        instalado "$p" || faltan+=("$p")
    done
    if (( ${#faltan[@]} )); then
        echo "Instalando: ${faltan[*]}"
        $SUDO dnf install -y "${faltan[@]}" || { fallo "No se pudieron instalar: ${faltan[*]}"; terminar; }
    fi
    if ! config_root; then
        echo "Creando la config 'root' de snapper sobre /"
        $SUDO snapper -c root create-config / || { fallo "No se pudo crear la config 'root' de snapper"; terminar; }
    fi
    # Escribir la acción de dnf solo si falta o cambió
    if ! accion_al_dia; then
        tmp=$(mktemp)
        printf '%s\n' "$ACCION_TEXTO" > "$tmp"
        $SUDO install -D -m 644 "$tmp" "$ACCION" && echo "Escrito $ACCION" || fallo "No se pudo escribir $ACCION"
        rm -f "$tmp"
    fi
    if ! timer_activo; then
        $SUDO systemctl enable --now $TIMER || fallo "No se pudo activar $TIMER"
    fi
    echo "Snapshot antes y después de cada dnf install/update/remove. Limpieza automática activa."
    echo "Ver la lista: sudo snapper -c root list   ·   Restaurar: Btrfs Assistant → Snapper → Restore"
    terminar
}

comprobar() {
    local p pendientes=0
    if ! raiz_btrfs; then
        echo "  ✗ / no es btrfs: no se pueden hacer snapshots"; exit 1
    fi
    echo "Paquetes:"
    for p in "${PAQUETES[@]}"; do
        if instalado "$p"; then echo "  ✓ $p"
        elif [[ -n $(dnf repoquery -q --available --qf '%{name}\n' "$p" 2>/dev/null) ]]; then
            echo "  · $p: sin instalar (se instalará)"; pendientes=$((pendientes+1))
        else
            fallo "$p: no está en los repositorios"
        fi
    done
    echo "Configuración:"
    if config_root; then echo "  ✓ Config 'root' de snapper"
    else echo "  · Sin config 'root' de snapper (se creará)"; pendientes=$((pendientes+1)); fi
    if accion_al_dia; then echo "  ✓ $ACCION"
    else echo "  · $ACCION falta o es distinta (se escribirá)"; pendientes=$((pendientes+1)); fi
    if timer_activo; then echo "  ✓ $TIMER activo"
    else echo "  · $TIMER sin activar (se activará)"; pendientes=$((pendientes+1)); fi
    echo
    (( ${#FALLOS[@]} )) && terminar
    if (( pendientes )); then
        echo "Falta configurar $pendientes cosa(s): ejecuta ./snapshots.sh"
        exit 1
    fi
    echo "Todo configurado."
}

quitar() {
    if [[ -f $ACCION ]]; then
        $SUDO rm -f "$ACCION" && echo "Quitado $ACCION: dnf ya no hace snapshots" || fallo "No se pudo borrar $ACCION"
    fi
    if systemctl is-enabled --quiet $TIMER 2>/dev/null || systemctl is-active --quiet $TIMER; then
        $SUDO systemctl disable --now $TIMER && echo "$TIMER apagado" || fallo "No se pudo apagar $TIMER"
    fi
    echo "Los snapshots que ya hay se quedan (borrar: sudo snapper -c root delete N-M, o Btrfs Assistant)."
    echo "Paquetes sin tocar (desinstalar: sudo dnf remove ${PAQUETES[*]})."
    terminar
}

case "$1" in
    "") configurar ;;
    --comprobar) comprobar ;;
    --quitar) quitar ;;
    *)
        echo "Opción desconocida: $1"
        echo "Uso: ./snapshots.sh [--comprobar | --quitar]"
        exit 2
        ;;
esac
