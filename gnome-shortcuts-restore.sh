#!/bin/bash
# gnome-shortcuts-restore.sh: restaura mis atajos de teclado de GNOME y muestra "Cerrar sesión" en el menú de apagado.
# No instala nada, no pide sudo y no toca otras preferencias. Sirve en cualquier distribución.
#
#   ./gnome-shortcuts-restore.sh              aplica los atajos (y Bloq Mayús como Ctrl) y muestra "Cerrar sesión"
#   ./gnome-shortcuts-restore.sh --comprobar  no cambia nada: dice qué falta o es distinto
#   ./gnome-shortcuts-restore.sh --reset      devuelve todo esto a los valores de fábrica

if (( EUID == 0 )); then
    echo "No lo ejecutes con sudo: cambiaría la configuración de root, no la tuya."
    exit 1
fi

WM=org.gnome.desktop.wm.keybindings
SHELL_KB=org.gnome.shell.keybindings
MUTTER=org.gnome.mutter.keybindings
MEDIA=org.gnome.settings-daemon.plugins.media-keys
ENTRADA=org.gnome.desktop.input-sources
GSHELL=org.gnome.shell
RUTA=/org/gnome/settings-daemon/plugins/media-keys/custom-keybindings

# "esquema clave valor". Primero, los que dejan libres teclas que usan los demás.
ATAJOS=(
    "$MEDIA screensaver ['<Control><Alt>l']"
    "$MEDIA rotate-video-lock-static ['XF86RotationLockToggle']"
    "$WM minimize ['<Super>m']"
    "$WM switch-input-source []"
    "$WM switch-input-source-backward []"
    "$SHELL_KB focus-active-notification []"

    # Ventanas
    "$MUTTER toggle-tiled-left ['<Super>h']"
    "$MUTTER toggle-tiled-right ['<Super>l']"
    "$WM maximize ['<Super>k']"
    "$WM unmaximize ['<Super>j', '<Alt>F5']"
    "$WM toggle-maximized ['<Super>f', '<Alt>F10']"
    "$WM close ['<Shift><Super>q', '<Alt>F4']"
    "$WM show-desktop ['<Super><Shift>m']"
    "$WM switch-windows ['<Super>Tab']"
    "$WM switch-windows-backward ['<Shift><Super>Tab']"
    "$WM switch-applications ['<Alt>Tab']"
    "$WM switch-applications-backward ['<Shift><Alt>Tab']"
    "$WM move-to-monitor-up ['<Super><Shift>Up']"
    "$WM move-to-monitor-down ['<Super><Shift>Down']"

    # Escritorios
    "$WM switch-to-workspace-left ['<Super>Page_Up', '<Super>KP_Prior', '<Super><Alt>Left', '<Control><Alt>Left', '<Control><Super>h']"
    "$WM switch-to-workspace-right ['<Super>Page_Down', '<Super>KP_Next', '<Super><Alt>Right', '<Control><Alt>Right', '<Control><Super>l']"
    "$WM move-to-workspace-left ['<Super><Shift>Page_Up', '<Super><Shift>KP_Prior', '<Super><Shift><Alt>Left', '<Control><Shift><Alt>Left', '<Super><Shift>h']"
    "$WM move-to-workspace-right ['<Super><Shift>Page_Down', '<Super><Shift>KP_Next', '<Super><Shift><Alt>Right', '<Control><Shift><Alt>Right', '<Super><Shift>l']"
    "$SHELL_KB shift-overview-up ['<Super><Alt>Up', '<Super><Shift>k']"
    "$SHELL_KB shift-overview-down ['<Super><Alt>Down', '<Super><Shift>j']"

    # Paneles y aplicaciones
    "$SHELL_KB toggle-message-tray ['<Super>v', '<Super>o']"
    "$SHELL_KB toggle-quick-settings ['<Super>s']"
    "$MEDIA control-center ['<Super>comma']"
    "$MEDIA www ['<Super>b']"
)
# Super+N: escritorio N (en vez de la aplicación N del dash); Super+Shift+N: mover la ventana
for n in {1..9}; do
    ir= mover=
    (( n == 1 )) && { ir="'<Super>Home', "; mover="'<Super><Shift>Home', "; }
    ATAJOS+=("$SHELL_KB switch-to-application-$n []"
             "$WM switch-to-workspace-$n [$ir'<Super>$n']"
             "$WM move-to-workspace-$n [$mover'<Super><Shift>$n']")
done

# Usan teclas (Super+L, Super+O) que de fábrica tiene reservadas gsd-media-keys, otro proceso.
# Se vacían y se asignan tras una pausa: si no, el ajuste queda bien pero la tecla puede no responder.
CON_PAUSA=" $MUTTER toggle-tiled-right $SHELL_KB toggle-message-tray "

# Super+T: la primera terminal que haya instalada
TERMINAL_CMD="ptyxis --new-window"
for c in "ptyxis --new-window" "kgx" "gnome-terminal"; do
    command -v "${c%% *}" >/dev/null && { TERMINAL_CMD=$c; break; }
done

# "id|tecla|comando|nombre"
PROPIOS=(
    "retoques-terminal|<Super>t|$TERMINAL_CMD|Terminal"
    "retoques-nautilus|<Super>e|nautilus --new-window|Archivos (nueva ventana)"
    "retoques-editor|<Super>n|gnome-text-editor --new-window|Editor de texto (nueva ventana)"
)

FALLOS=()
fallo() { FALLOS+=("$1"); echo "  ✗ $1"; }
poner() { gsettings set "$1" "$2" "$3" 2>/dev/null || fallo "No se pudo cambiar '$1 $2' (¿ya no existe en esta versión de GNOME?)"; }
leer()  { local v; v=$(gsettings get "$1" "$2" 2>/dev/null) || return 1; echo "${v#@as }"; }
con_pausa() { [[ $CON_PAUSA == *" $1 $2 "* ]]; }

# Añadir o quitar un elemento de una lista de gsettings sin tocar los demás
agregar() { # esquema clave elemento
    local l; l=$(leer "$1" "$2") || { fallo "No se pudo leer '$1 $2'"; return; }
    [[ $l == *"'$3'"* ]] && return
    if [[ $l == "[]" ]]; then poner "$1" "$2" "['$3']"; else poner "$1" "$2" "${l%]}, '$3']"; fi
}
quitar() { # esquema clave elemento
    local l; l=$(leer "$1" "$2") || { fallo "No se pudo leer '$1 $2'"; return; }
    [[ $l == *"'$3'"* ]] || return
    l=${l//"'$3', "/}; l=${l//", '$3'"/}; l=${l//"'$3'"/}
    poner "$1" "$2" "$l"
}

terminar() {
    echo
    if (( ${#FALLOS[@]} )); then
        echo "Terminado con ${#FALLOS[@]} problema(s):"; printf '  - %s\n' "${FALLOS[@]}"; exit 1
    fi
    echo "$1"; exit 0
}

aplicar() {
    local a e c v id tecla cmd nombre
    for a in "${ATAJOS[@]}"; do
        read -r e c v <<<"$a"
        if con_pausa "$e" "$c"; then poner "$e" "$c" "[]"; else poner "$e" "$c" "$v"; fi
    done
    sleep 1
    for a in "${ATAJOS[@]}"; do
        read -r e c v <<<"$a"
        con_pausa "$e" "$c" && poner "$e" "$c" "$v"
    done
    for a in "${PROPIOS[@]}"; do
        IFS='|' read -r id tecla cmd nombre <<<"$a"
        command -v "${cmd%% *}" >/dev/null || { fallo "$nombre: el programa no está instalado, se omite $tecla"; continue; }
        e=$MEDIA.custom-keybinding:$RUTA/$id/
        poner "$e" name "$nombre"; poner "$e" command "$cmd"; poner "$e" binding "$tecla"
        agregar "$MEDIA" custom-keybindings "$RUTA/$id/"
    done
    agregar "$ENTRADA" xkb-options ctrl:nocaps
    # GNOME oculta "Cerrar sesión" si solo hay un usuario y un tipo de sesión
    [[ $(leer "$GSHELL" always-show-log-out) == true ]] || poner "$GSHELL" always-show-log-out true
    terminar "Atajos aplicados. Si alguno no responde, cierra sesión y vuelve a entrar."
}

comprobar() {
    local a e c v id tecla cmd nombre actual mal=0
    distinto() { echo "  · $1"; mal=$((mal+1)); }
    for a in "${ATAJOS[@]}"; do
        read -r e c v <<<"$a"
        if ! actual=$(leer "$e" "$c"); then distinto "Ya no existe: $e $c"
        elif [[ $actual != "$v" ]]; then distinto "$c: $actual (debería ser $v)"; fi
    done
    for a in "${PROPIOS[@]}"; do
        IFS='|' read -r id tecla cmd nombre <<<"$a"
        e=$MEDIA.custom-keybinding:$RUTA/$id/
        command -v "${cmd%% *}" >/dev/null || distinto "$nombre: el programa no está instalado"
        [[ $(leer "$MEDIA" custom-keybindings) == *"'$RUTA/$id/'"* && $(leer "$e" binding) == "'$tecla'" \
           && $(leer "$e" command) == "'$cmd'" ]] || distinto "$tecla ($nombre): falta o es distinto"
    done
    [[ $(leer "$ENTRADA" xkb-options) == *"'ctrl:nocaps'"* ]] || distinto "Bloq Mayús no funciona como Ctrl"
    [[ $(leer "$GSHELL" always-show-log-out) == true ]] || distinto "\"Cerrar sesión\" no está activado en el menú de apagado"
    (( mal )) && { echo "$mal diferencia(s)."; exit 1; }
    echo "Todos los atajos están como en el script."
}

restablecer() {
    local a e c v id k
    for a in "${ATAJOS[@]}"; do
        read -r e c v <<<"$a"
        gsettings reset "$e" "$c" 2>/dev/null || fallo "No se pudo restablecer '$e $c'"
    done
    for a in "${PROPIOS[@]}"; do
        id=${a%%|*}
        quitar "$MEDIA" custom-keybindings "$RUTA/$id/"
        for k in name command binding; do gsettings reset "$MEDIA.custom-keybinding:$RUTA/$id/" $k; done
    done
    quitar "$ENTRADA" xkb-options ctrl:nocaps
    gsettings reset "$GSHELL" always-show-log-out 2>/dev/null || fallo "No se pudo restablecer '$GSHELL always-show-log-out'"
    terminar "Atajos de fábrica. Tus otros atajos personalizados no se han tocado."
}

case "${1:-}" in
    "")          aplicar ;;
    --comprobar) comprobar ;;
    --reset)     restablecer ;;
    -h|--help|--ayuda) sed -n '2,/^$/s/^# \{0,1\}//p' "$0" ;;
    *) echo "Opción desconocida: $1"; echo "Uso: $0 [--comprobar | --reset]"; exit 2 ;;
esac
