#!/bin/bash
# Uso:
#   ./retoques.sh              aplica los retoques
#   ./retoques.sh --reset      deja todo como viene GNOME de fábrica
#   ./retoques.sh --reset full igual, y además desinstala xdg-terminal-exec y ulauncher
#                              (los usan Super+T y Super+Espacio)
#   ./retoques.sh --comprobar  no cambia nada: revisa que claves y paquetes sigan existiendo
#                              (útil al instalar una versión nueva de GNOME/Fedora)
# Sin sudo: el script lo pide solo para instalar (o desinstalar) paquetes.

# Con sudo, gsettings cambiaría la configuración de root y no la del usuario
if (( EUID == 0 )); then
    echo "No lo ejecutes con sudo: cambiaría la configuración de root, no la tuya."
    echo "Usa: ./retoques.sh ${*}   (pedirá la contraseña solo cuando haga falta)"
    exit 1
fi

CLAVES=(
    "org.gnome.desktop.input-sources xkb-options"
    "org.gnome.shell.keybindings toggle-message-tray"
    "org.gnome.settings-daemon.plugins.media-keys rotate-video-lock-static"
    "org.gnome.desktop.wm.keybindings minimize"
    "org.gnome.desktop.wm.keybindings show-desktop"
    "org.gnome.settings-daemon.plugins.media-keys screensaver"
    "org.gnome.mutter.keybindings toggle-tiled-left"
    "org.gnome.mutter.keybindings toggle-tiled-right"
    "org.gnome.desktop.wm.keybindings maximize"
    "org.gnome.desktop.wm.keybindings unmaximize"
    "org.gnome.desktop.wm.keybindings switch-to-workspace-left"
    "org.gnome.desktop.wm.keybindings switch-to-workspace-right"
    "org.gnome.shell.keybindings shift-overview-up"
    "org.gnome.shell.keybindings shift-overview-down"
    "org.gnome.desktop.wm.keybindings move-to-workspace-left"
    "org.gnome.desktop.wm.keybindings move-to-workspace-right"
    "org.gnome.desktop.wm.keybindings close"
    "org.gnome.desktop.wm.keybindings switch-windows"
    "org.gnome.desktop.wm.keybindings switch-windows-backward"
    "org.gnome.desktop.wm.keybindings switch-applications"
    "org.gnome.desktop.wm.keybindings switch-applications-backward"
    "org.gnome.settings-daemon.plugins.media-keys control-center"
    "org.gnome.desktop.wm.keybindings toggle-maximized"
    "org.gnome.settings-daemon.plugins.media-keys www"
    "org.gnome.shell.keybindings focus-active-notification"
    "org.gnome.desktop.wm.keybindings switch-input-source"
    "org.gnome.desktop.wm.keybindings switch-input-source-backward"
)
# Super+1..9: escritorios 1..9 (en lugar de abrir la aplicación N del dash); Super+Shift+1..9: mover ventana
for n in {1..9}; do
    CLAVES+=("org.gnome.desktop.wm.keybindings switch-to-workspace-$n"
             "org.gnome.desktop.wm.keybindings move-to-workspace-$n"
             "org.gnome.shell.keybindings switch-to-application-$n")
done

# Atajo propio Super+T -> terminal por defecto (xdg-terminal-exec)
TERM_RUTA=/org/gnome/settings-daemon/plugins/media-keys/custom-keybindings/retoques-terminal/
TERM_ESQUEMA=org.gnome.settings-daemon.plugins.media-keys.custom-keybinding:$TERM_RUTA
# Terminal preferida para xdg-terminal-exec; ":new-window" para que cada Super+T abra una ventana nueva
TERM_LISTA=~/.config/xdg-terminals.list
TERM_ENTRADA="org.gnome.Ptyxis.desktop:new-window"

# Atajo propio Super+E -> ventana nueva de Archivos (Nautilus) en la carpeta personal
ARCH_RUTA=/org/gnome/settings-daemon/plugins/media-keys/custom-keybindings/retoques-nautilus/
ARCH_ESQUEMA=org.gnome.settings-daemon.plugins.media-keys.custom-keybinding:$ARCH_RUTA

# Atajo propio Super+N -> ventana nueva del Editor de texto
EDIT_RUTA=/org/gnome/settings-daemon/plugins/media-keys/custom-keybindings/retoques-editor/
EDIT_ESQUEMA=org.gnome.settings-daemon.plugins.media-keys.custom-keybinding:$EDIT_RUTA

# Atajo propio Super+Espacio -> mostrar / ocultar Ulauncher
ULAU_RUTA=/org/gnome/settings-daemon/plugins/media-keys/custom-keybindings/ulauncher-toggle/
ULAU_ESQUEMA=org.gnome.settings-daemon.plugins.media-keys.custom-keybinding:$ULAU_RUTA

# Alacritty: barra de título oscura (solo si está instalado; el script no lo instala)
ALAC_CONF=~/.config/alacritty/alacritty.toml
[[ ! -f $ALAC_CONF && -f ~/.alacritty.toml ]] && ALAC_CONF=~/.alacritty.toml
ALAC_LINEA='decorations_theme_variant = "Dark"'

# Paquetes que hacen falta
PAQUETES=(xdg-terminal-exec ulauncher)   # para Super+T y Super+Espacio

instalado() { rpm -q "$1" >/dev/null 2>&1; }

# Errores acumulados para el resumen final
FALLOS=()
fallo() { FALLOS+=("$1"); echo "  ✗ $1"; }

# poner ESQUEMA CLAVE VALOR: como gsettings set, pero apunta el fallo si la clave ya no existe
poner() {
    gsettings set "$1" "$2" "$3" 2>/dev/null \
        || fallo "No se pudo cambiar '$1 $2' (¿clave renombrada o quitada en esta versión de GNOME?)"
}

# Añadir / quitar una ruta de la lista de atajos personalizados sin tocar las demás
LISTA_ATAJOS="org.gnome.settings-daemon.plugins.media-keys custom-keybindings"
agregar_atajo() {
    local lista
    lista=$(gsettings get $LISTA_ATAJOS)
    [[ "$lista" == *"'$1'"* ]] && return
    if [[ "$lista" == "@as []" || "$lista" == "[]" ]]; then
        poner $LISTA_ATAJOS "['$1']"
    else
        poner $LISTA_ATAJOS "${lista%]}, '$1']"
    fi
}
quitar_atajo() {
    local lista
    lista=$(gsettings get $LISTA_ATAJOS)
    lista=${lista//"'$1', "/}
    lista=${lista//", '$1'"/}
    lista=${lista//"'$1'"/}
    gsettings set $LISTA_ATAJOS "$lista"
}

# Poner ALAC_LINEA en la sección [window], sin tocar el resto del archivo
alacritty_oscuro() {
    if [[ ! -f $ALAC_CONF ]]; then
        mkdir -p "${ALAC_CONF%/*}" && printf '[window]\n%s\n' "$ALAC_LINEA" > "$ALAC_CONF"
    elif grep -qE '^[[:space:]]*decorations_theme_variant[[:space:]]*=' "$ALAC_CONF"; then
        sed -i --follow-symlinks -E "s/^[[:space:]]*decorations_theme_variant[[:space:]]*=.*/$ALAC_LINEA/" "$ALAC_CONF"
    elif grep -qE '^[[:space:]]*\[window\]' "$ALAC_CONF"; then
        sed -i --follow-symlinks -E "/^[[:space:]]*\[window\]/a $ALAC_LINEA" "$ALAC_CONF"
    elif grep -qE '^[[:space:]]*window[[:space:]]*[.=]' "$ALAC_CONF"; then
        return 1   # window escrito en otro formato: añadir [window] rompería el archivo
    else
        printf '\n[window]\n%s\n' "$ALAC_LINEA" >> "$ALAC_CONF"
    fi
}

comprobar() {
    local problemas=0 clave p
    echo "Versión: $(gnome-shell --version 2>/dev/null)"

    echo "Claves de configuración:"
    for clave in "${CLAVES[@]}"; do
        gsettings range $clave >/dev/null 2>&1 && continue
        echo "  ✗ No existe: $clave"; problemas=$((problemas+1))
    done
    if ! gsettings list-relocatable-schemas | grep -qx org.gnome.settings-daemon.plugins.media-keys.custom-keybinding; then
        echo "  ✗ No existen los atajos personalizados (custom-keybinding): Super+T, Super+E, Super+N y Super+Espacio no funcionarían"
        problemas=$((problemas+1))
    fi

    echo "Paquetes:"
    for p in "${PAQUETES[@]}"; do
        instalado "$p" && continue
        if [[ -n $(dnf repoquery -q --available --qf '%{name}\n' "$p" 2>/dev/null) ]]; then
            echo "  · $p: sin instalar, pero disponible (se instalará)"
        else
            echo "  ✗ $p: no está en los repositorios"; problemas=$((problemas+1))
        fi
    done

    echo "Terminal:"
    if instalado ptyxis && ! grep -q '^\[Desktop Action new-window\]' /usr/share/applications/org.gnome.Ptyxis.desktop 2>/dev/null; then
        echo "  ✗ Ptyxis ya no tiene la acción 'new-window': Super+T podría no abrir ventanas nuevas"
        problemas=$((problemas+1))
    fi

    echo "Archivos:"
    if ! command -v nautilus >/dev/null; then
        echo "  ✗ Nautilus no está instalado: Super+E no abriría nada"
        problemas=$((problemas+1))
    elif ! nautilus --help 2>&1 | grep -q -- '--new-window'; then
        echo "  ✗ Nautilus ya no tiene la opción --new-window: Super+E podría no abrir ventanas nuevas"
        problemas=$((problemas+1))
    fi

    echo "Editor de texto:"
    if ! command -v gnome-text-editor >/dev/null; then
        echo "  ✗ gnome-text-editor no está instalado: Super+N no abriría nada"
        problemas=$((problemas+1))
    fi

    echo "Ulauncher:"
    if instalado ulauncher && ! command -v ulauncher-toggle >/dev/null; then
        echo "  ✗ ulauncher ya no trae ulauncher-toggle: Super+Espacio no abriría nada"
        problemas=$((problemas+1))
    fi

    echo
    if (( problemas )); then
        echo "Hay $problemas problema(s). Revisa esas líneas antes de ejecutar ./retoques.sh"
        return 1
    fi
    echo "Todo en orden: el script debería funcionar en esta versión."
}

case "$1" in
    --reset|--reset-full|--reset_full)
        full=0
        case "$1 $2" in
            "--reset full"|"--reset --full"|--reset-full*|--reset_full*) full=1 ;;
            "--reset ") ;;
            *) echo "Opción desconocida: $2 (¿querías --reset full?)"; exit 1 ;;
        esac
        for clave in "${CLAVES[@]}"; do
            gsettings reset $clave 2>/dev/null
        done
        # Quitar solo los atajos Super+T, Super+E, Super+N y Super+Espacio de la lista de atajos personalizados
        quitar_atajo "$TERM_RUTA"
        quitar_atajo "$ARCH_RUTA"
        quitar_atajo "$EDIT_RUTA"
        quitar_atajo "$ULAU_RUTA"
        for k in name command binding; do
            gsettings reset "$TERM_ESQUEMA" $k
            gsettings reset "$ARCH_ESQUEMA" $k
            gsettings reset "$EDIT_ESQUEMA" $k
            gsettings reset "$ULAU_ESQUEMA" $k
        done
        # Borrar xdg-terminals.list solo si lo creó este script (contenido sin tocar)
        [[ -f $TERM_LISTA && "$(cat "$TERM_LISTA")" == "$TERM_ENTRADA" ]] && rm "$TERM_LISTA"
        # Alacritty: quitar solo la línea que pone este script
        [[ -f $ALAC_CONF ]] && sed -i --follow-symlinks "/^$ALAC_LINEA\$/d" "$ALAC_CONF"
        echo "Listo: teclado, atajos y barra de Alacritty restaurados a los valores de fábrica."
        if (( full )); then
            sobran=()
            for p in "${PAQUETES[@]}"; do
                instalado "$p" && sobran+=("$p")
            done
            if (( ${#sobran[@]} )); then
                echo "Desinstalando: ${sobran[*]}"
                sudo dnf remove -y "${sobran[@]}" || { echo "No se pudo desinstalar: ${sobran[*]}"; exit 1; }
            fi
        fi
        exit 0
        ;;
    --comprobar)
        comprobar
        exit $?
        ;;
    "")
        ;;
    *)
        echo "Opción desconocida: $1"
        echo "Uso: $0 [--reset [full] | --comprobar]"
        exit 1
        ;;
esac

actual=$(gsettings get org.gnome.desktop.input-sources xkb-options)
if [[ "$actual" == *"ctrl:nocaps"* ]]; then
    echo "Ya estaba configurado."
elif [[ "$actual" == "@as []" || "$actual" == "[]" ]]; then
    poner org.gnome.desktop.input-sources xkb-options "['ctrl:nocaps']"
else
    poner org.gnome.desktop.input-sources xkb-options "${actual%]}, 'ctrl:nocaps']"
fi
echo "Bloq Mayús ahora funciona como Ctrl."

# --- Super+H/J/K/L en lugar de Super+flechas ---
# Primero se mueven los atajos que ocupaban Super+H y Super+L
# Calendario y notificaciones son el mismo panel de la barra: Super+O y Super+V. Se libera Super+M,
# y Super+O se quita del bloqueo de rotación de pantalla (la tecla física de rotación se mantiene).
poner org.gnome.settings-daemon.plugins.media-keys rotate-video-lock-static "['XF86RotationLockToggle']"
poner org.gnome.shell.keybindings toggle-message-tray "['<Super>v', '<Super>o']"
poner org.gnome.desktop.wm.keybindings minimize "['<Super>m']"               # minimizar: Super+H -> Super+M
poner org.gnome.desktop.wm.keybindings show-desktop "['<Super><Shift>m']"    # minimizar todas (mostrar escritorio); de fábrica sin atajo
poner org.gnome.settings-daemon.plugins.media-keys screensaver "['<Control><Alt>l']"  # bloquear: Super+L -> Ctrl+Alt+L

poner org.gnome.mutter.keybindings toggle-tiled-left "['<Super>h']"
poner org.gnome.mutter.keybindings toggle-tiled-right "['<Super>l']"
poner org.gnome.desktop.wm.keybindings maximize "['<Super>k']"
poner org.gnome.desktop.wm.keybindings unmaximize "['<Super>j', '<Alt>F5']"
echo "Ventanas: Super+H/L mitades, Super+K maximizar, Super+J restaurar."
echo "Super+O o Super+V: abrir el calendario y las notificaciones de la barra."
echo "  (si Super+O no responde la primera vez, cierra sesión y vuelve a entrar)"
echo "Minimizar: Super+M; todas: Super+Shift+M. Bloquear pantalla: Ctrl+Alt+L."

# --- Ctrl+Super+H/L y Super+Shift+J/K igual que Super+Alt+flechas (las flechas se mantienen) ---
poner org.gnome.desktop.wm.keybindings switch-to-workspace-left "['<Super>Page_Up', '<Super>KP_Prior', '<Super><Alt>Left', '<Control><Alt>Left', '<Control><Super>h']"
poner org.gnome.desktop.wm.keybindings switch-to-workspace-right "['<Super>Page_Down', '<Super>KP_Next', '<Super><Alt>Right', '<Control><Alt>Right', '<Control><Super>l']"
poner org.gnome.shell.keybindings shift-overview-up "['<Super><Alt>Up', '<Super><Shift>k']"
poner org.gnome.shell.keybindings shift-overview-down "['<Super><Alt>Down', '<Super><Shift>j']"
echo "Ctrl+Super+H/L: escritorio anterior/siguiente. Super+Shift+K/J: como Super+Alt+arriba/abajo."

# --- Super+Shift+H/L: mover la ventana al escritorio anterior/siguiente ---
poner org.gnome.desktop.wm.keybindings move-to-workspace-left "['<Super><Shift>Page_Up', '<Super><Shift>KP_Prior', '<Super><Shift><Alt>Left', '<Control><Shift><Alt>Left', '<Super><Shift>h']"
poner org.gnome.desktop.wm.keybindings move-to-workspace-right "['<Super><Shift>Page_Down', '<Super><Shift>KP_Next', '<Super><Shift><Alt>Right', '<Control><Shift><Alt>Right', '<Super><Shift>l']"
echo "Super+Shift+H/L: mover la ventana al escritorio anterior/siguiente."

# --- Super+Shift+Q cierra la ventana (Alt+F4 se mantiene) ---
poner org.gnome.desktop.wm.keybindings close "['<Shift><Super>q', '<Alt>F4']"
echo "Super+Shift+Q: cerrar ventana (Alt+F4 sigue funcionando)."

# --- Super+Tab: ventana a ventana, sin agrupar por aplicación; Alt+Tab: aplicaciones agrupadas ---
# (Super+Tab solo muestra las del escritorio actual: org.gnome.shell.window-switcher current-workspace-only, true de fábrica)
poner org.gnome.desktop.wm.keybindings switch-windows "['<Super>Tab']"
poner org.gnome.desktop.wm.keybindings switch-windows-backward "['<Shift><Super>Tab']"
poner org.gnome.desktop.wm.keybindings switch-applications "['<Alt>Tab']"
poner org.gnome.desktop.wm.keybindings switch-applications-backward "['<Shift><Alt>Tab']"
echo "Super+Tab: cambiar entre ventanas sueltas; Alt+Tab: entre aplicaciones (agrupadas)."

# --- Super+, abre Configuración de GNOME (de fábrica sin atajo) ---
poner org.gnome.settings-daemon.plugins.media-keys control-center "['<Super>comma']"
echo "Super+,: abrir Configuración."

# --- Super+F maximiza / restaura la ventana (Alt+F10 se mantiene) ---
poner org.gnome.desktop.wm.keybindings toggle-maximized "['<Super>f', '<Alt>F10']"
echo "Super+F: maximizar o restaurar la ventana (Alt+F10 sigue funcionando)."

# --- Super+1..9: ir al escritorio N (si existe; si no, no hace nada) ---
# De fábrica Super+N abre la aplicación N del dash: se quita para que no choquen.
for n in {1..9}; do
    poner org.gnome.shell.keybindings switch-to-application-$n "[]"
    if (( n == 1 )); then
        poner org.gnome.desktop.wm.keybindings switch-to-workspace-1 "['<Super>Home', '<Super>1']"  # Super+Inicio se mantiene
    else
        poner org.gnome.desktop.wm.keybindings switch-to-workspace-$n "['<Super>$n']"
    fi
done
echo "Super+1..9: ir al escritorio 1..9 (si existe)."

# --- Super+Shift+1..9: mover la ventana al escritorio N (si existe) ---
for n in {1..9}; do
    if (( n == 1 )); then
        poner org.gnome.desktop.wm.keybindings move-to-workspace-1 "['<Super><Shift>Home', '<Super><Shift>1']"  # Super+Shift+Inicio se mantiene
    else
        poner org.gnome.desktop.wm.keybindings move-to-workspace-$n "['<Super><Shift>$n']"
    fi
done
echo "Super+Shift+1..9: mover la ventana al escritorio 1..9 (si existe)."

# --- Super+B abre el navegador (de fábrica sin atajo) ---
poner org.gnome.settings-daemon.plugins.media-keys www "['<Super>b']"
echo "Super+B: abrir el navegador."

# --- Super+Espacio libre: sin atajo para cambiar la distribución del teclado ---
poner org.gnome.desktop.wm.keybindings switch-input-source "[]"
poner org.gnome.desktop.wm.keybindings switch-input-source-backward "[]"
echo "Super+Espacio y Super+Shift+Espacio ya no cambian la distribución del teclado."

# --- Paquetes (xdg-terminal-exec, ulauncher) ---
# Si un paquete falla (p. ej. aún no está para la nueva versión de Fedora) se sigue con el resto.
faltan=()
for p in "${PAQUETES[@]}"; do
    instalado "$p" || faltan+=("$p")
done
if (( ${#faltan[@]} )); then
    echo "Instalando: ${faltan[*]}"
    if ! sudo dnf install -y "${faltan[@]}"; then
        echo "Falló la instalación conjunta; probando paquete por paquete..."
        for p in "${faltan[@]}"; do
            sudo dnf install -y "$p" || fallo "No se pudo instalar $p"
        done
    fi
fi

# --- Super+T: abrir la terminal por defecto ---
instalado xdg-terminal-exec || fallo "Super+T no abrirá nada: falta xdg-terminal-exec"
poner "$TERM_ESQUEMA" name "Terminal"
poner "$TERM_ESQUEMA" command "xdg-terminal-exec"
poner "$TERM_ESQUEMA" binding "<Super>t"
agregar_atajo "$TERM_RUTA"
# Ptyxis solo trae al frente su ventana si se lanza sin argumentos: pedir ventana nueva.
# No se pisa el archivo si ya existe (por si se eligió otra terminal a mano).
if [[ ! -f $TERM_LISTA ]] && instalado ptyxis; then
    mkdir -p ~/.config
    echo "$TERM_ENTRADA" > "$TERM_LISTA"
fi
echo "Super+T: abrir una ventana nueva de la terminal por defecto (xdg-terminal-exec)."

# --- Super+E: abrir una ventana nueva de Archivos (Nautilus) ---
# Atajo propio con --new-window: la acción de GNOME "carpeta personal" (media-keys home)
# reutiliza la ventana abierta en vez de abrir otra.
command -v nautilus >/dev/null || fallo "Super+E no abrirá nada: falta Nautilus"
poner "$ARCH_ESQUEMA" name "Archivos (nueva ventana)"
poner "$ARCH_ESQUEMA" command "nautilus --new-window"
poner "$ARCH_ESQUEMA" binding "<Super>e"
agregar_atajo "$ARCH_RUTA"
echo "Super+E: abrir una ventana nueva de Archivos en la carpeta personal."

# --- Super+N: abrir una ventana nueva del Editor de texto ---
# Super+N de fábrica enfoca la notificación activa: se le quita el atajo.
command -v gnome-text-editor >/dev/null || fallo "Super+N no abrirá nada: falta gnome-text-editor"
poner org.gnome.shell.keybindings focus-active-notification "[]"
poner "$EDIT_ESQUEMA" name "Editor de texto (nueva ventana)"
poner "$EDIT_ESQUEMA" command "gnome-text-editor --new-window"
poner "$EDIT_ESQUEMA" binding "<Super>n"
agregar_atajo "$EDIT_RUTA"
echo "Super+N: abrir una ventana nueva del Editor de texto."

# --- Super+Espacio: mostrar / ocultar Ulauncher ---
# Va después de vaciar switch-input-source, que de fábrica usa Super+Espacio.
command -v ulauncher-toggle >/dev/null || fallo "Super+Espacio no abrirá nada: falta ulauncher-toggle"
poner "$ULAU_ESQUEMA" name "Ulauncher"
poner "$ULAU_ESQUEMA" command "ulauncher-toggle"
poner "$ULAU_ESQUEMA" binding "<Super>space"
agregar_atajo "$ULAU_RUTA"
echo "Super+Espacio: mostrar / ocultar Ulauncher."

# --- Alacritty: barra de título oscura ---
if command -v alacritty >/dev/null; then
    if alacritty_oscuro; then
        echo "Alacritty: barra de título oscura (se ve en las ventanas nuevas)."
    else
        fallo "No se pudo poner oscura la barra de Alacritty: añade a mano '$ALAC_LINEA' en [window] de $ALAC_CONF"
    fi
fi

# --- Resumen ---
echo
if (( ${#FALLOS[@]} )); then
    echo "Terminado con ${#FALLOS[@]} problema(s):"
    printf '  - %s\n' "${FALLOS[@]}"
    echo "Para más detalle: ./retoques.sh --comprobar"
    exit 1
fi
echo "Terminado: todo aplicado sin errores."
