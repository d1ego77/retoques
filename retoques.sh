#!/bin/bash
# Uso:
#   ./retoques.sh              aplica los retoques
#   ./retoques.sh --reset      deja todo como viene GNOME de fábrica
#   ./retoques.sh --reset full igual, y además desinstala las extensiones que instala el script
#   ./retoques.sh --comprobar  no cambia nada: revisa que claves y paquetes sigan existiendo
#                              (útil al instalar una versión nueva de GNOME/Fedora)
#   ./retoques.sh --logo         logo ThinkPad original (fedora-thinkpad-original/) en el fondo de escritorio
#   ./retoques.sh --logo_blue    logo ThinkPad azul (fedora-thinkpad-logos/) en el fondo de escritorio
#   ./retoques.sh --logo_white   logo ThinkPad blanco (fedora-thinkpad-original/) con tema claro y oscuro
#   ./retoques.sh --logo_fedora  vuelve a poner el logo de Fedora de fábrica
# Sin sudo: el script lo pide solo para instalar o copiar.

# Con sudo, gsettings cambiaría la configuración de root y no la del usuario
if (( EUID == 0 )); then
    echo "No lo ejecutes con sudo: cambiaría la configuración de root, no la tuya."
    echo "Usa: ./retoques.sh ${*}   (pedirá la contraseña solo cuando haga falta)"
    exit 1
fi

CLAVES=(
    "org.gnome.desktop.input-sources xkb-options"
    "org.gnome.shell.keybindings toggle-message-tray"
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
    "org.gnome.shell enabled-extensions"
)

# Atajo propio Super+T -> terminal por defecto (xdg-terminal-exec)
TERM_RUTA=/org/gnome/settings-daemon/plugins/media-keys/custom-keybindings/retoques-terminal/
TERM_ESQUEMA=org.gnome.settings-daemon.plugins.media-keys.custom-keybinding:$TERM_RUTA
# Terminal preferida para xdg-terminal-exec; ":new-window" para que cada Super+T abra una ventana nueva
TERM_LISTA=~/.config/xdg-terminals.list
TERM_ENTRADA="org.gnome.Ptyxis.desktop:new-window"

# Extensiones de los repositorios oficiales de Fedora: "paquete uuid"
EXTENSIONES=(
    "gnome-shell-extension-appindicator appindicatorsupport@rgcjonas.gmail.com" # iconos de bandeja (Discord, Steam...)
    "gnome-shell-extension-dash-to-dock dash-to-dock@micxgx.gmail.com"          # dock en el escritorio
)

# Configuración de Dash to Dock, parecida a la de Ubuntu: "clave valor"
DOCK_PAQUETE=gnome-shell-extension-dash-to-dock
DOCK_ESQUEMA=org.gnome.shell.extensions.dash-to-dock
DOCK_AJUSTES=(
    "dock-position 'LEFT'"
    "extend-height true"                       # de arriba abajo
    "height-fraction 0.9"
    "preferred-monitor -2"                     # -2: usar preferred-monitor-by-connector
    "preferred-monitor-by-connector 'eDP-1'"   # pantalla del portátil; si no existe, la principal
    "dash-max-icon-size 48"
    "icon-size-fixed true"                     # si no caben, scroll en vez de encoger los iconos
    "apply-custom-theme false"                 # sin el tema integrado: manda el de GNOME
    "custom-theme-shrink true"                 # compacto
    "transparency-mode 'DEFAULT'"              # la del tema
    "background-opacity 0.8"                   # solo se usa con transparency-mode 'FIXED'
    "running-indicator-style 'DOTS'"
    "show-show-apps-button true"
    "show-trash true"
    "show-mounts-network true"
    "shift-click-action 'launch'"              # Shift+clic: ventana nueva
    "shift-middle-click-action 'minimize'"     # Shift+clic central: minimizar
    "shortcut []"                              # libera Super+Q (cerrar ventana); Super+1..9 siguen
)

# --logo / --logo_blue / --logo_white: logo ThinkPad en el fondo (extensión Background Logo de Fedora).
# Los SVG se copian junto a los originales de Fedora con otro prefijo (no se pisan los originales):
#   --logo       fedora-thinkpad-original/ -> thinkpad_*.svg       (letras negras/blancas)
#   --logo_blue  fedora-thinkpad-logos/    -> thinkpad_blue_*.svg  (letras azules/blancas)
# Tema claro: *lightbackground.svg (letras oscuras); tema oscuro: *darkbackground.svg (letras blancas).
#   --logo_white como --logo, pero con *darkbackground.svg (letras blancas) también en el tema claro
LOGO_DIR="$(dirname "$(readlink -f "$0")")"
LOGO_DESTINO=/usr/share/fedora-logos
LOGO_EXT="gnome-shell-extension-background-logo background-logo@fedorahosted.org"
LOGO_ESQUEMA=org.gnome.shell.extensions.background-logo
LOGO_CLAVES=(logo-file logo-file-dark logo-always-visible)

# Todos los paquetes que hacen falta
PAQUETES=(gnome-extensions-app xdg-terminal-exec)   # xdg-terminal-exec: para Super+T
for e in "${EXTENSIONES[@]}"; do PAQUETES+=("${e%% *}"); done


instalado() { rpm -q "$1" >/dev/null 2>&1; }

# Errores acumulados para el resumen final
FALLOS=()
fallo() { FALLOS+=("$1"); echo "  ✗ $1"; }

# poner ESQUEMA CLAVE VALOR: como gsettings set, pero apunta el fallo si la clave ya no existe
poner() {
    gsettings set "$1" "$2" "$3" 2>/dev/null \
        || fallo "No se pudo cambiar '$1 $2' (¿clave renombrada o quitada en esta versión de GNOME?)"
}

# activar_extension PAQUETE UUID: la añade a enabled-extensions sin quitar las que ya estuvieran.
# Si se desactivó a mano en la app Extensiones (disabled-extensions), se respeta.
activar_extension() {
    local paquete=$1 uuid=$2 activas
    if ! instalado "$paquete"; then
        fallo "Extensión $uuid sin instalar: no se activa"
        return 1
    fi
    activas=$(gsettings get org.gnome.shell enabled-extensions)
    if [[ "$activas" != *"'$uuid'"* ]]; then
        if [[ "$activas" == "@as []" || "$activas" == "[]" ]]; then
            poner org.gnome.shell enabled-extensions "['$uuid']"
        else
            poner org.gnome.shell enabled-extensions "${activas%]}, '$uuid']"
        fi
    fi
    if [[ "$(gsettings get org.gnome.shell disabled-extensions)" == *"'$uuid'"* ]]; then
        echo "  · $uuid está desactivada a mano (app Extensiones): se deja así"
    else
        echo "Extensión activa: $uuid"
    fi
}

# Dash to Dock: aplicar DOCK_AJUSTES (solo si está instalada)
configurar_dock() {
    local a
    instalado "$DOCK_PAQUETE" || return 0   # el fallo ya lo apunta activar_extension
    for a in "${DOCK_AJUSTES[@]}"; do
        poner "$DOCK_ESQUEMA" "${a%% *}" "${a#* }"
    done
    echo "Dash to Dock configurado (a la izquierda, altura completa, sin usar Super+Q)."
}

# poner_logo CARPETA PREFIJO NOMBRE [blanco]: copiar los SVG de CARPETA junto a los de Fedora como PREFIJO*.svg
# y ponerlos en el fondo de todos los escritorios. Con "blanco", el blanco también con tema claro
poner_logo() {
    local origen=$1 prefijo=$2 nombre=$3 blanco=${4:-} paquete=${LOGO_EXT%% *} uuid=${LOGO_EXT#* } f destino
    if [[ ! -f $origen/fedora_lightbackground.svg || ! -f $origen/fedora_darkbackground.svg ]]; then
        echo "No encuentro los logos en $origen"; exit 1
    fi
    if ! instalado "$paquete"; then
        echo "Instalando: $paquete"
        sudo dnf install -y "$paquete" || fallo "No se pudo instalar $paquete"
    fi
    # Copiar (solo si cambian) en /usr/share/fedora-logos
    local copiados=1
    for f in "$origen"/fedora_*.svg; do
        destino=$LOGO_DESTINO/$prefijo$(basename "$f" | sed 's/^fedora_//')
        cmp -s "$f" "$destino" && continue
        sudo install -m 644 "$f" "$destino" || { fallo "No se pudo copiar $destino"; copiados=0; }
    done
    # Sin los archivos copiados no se cambia el fondo (se quedaría sin logo)
    if (( ! copiados )); then
        echo "No se cambia el logo: faltan archivos (ejecútalo desde una terminal para que sudo pida la contraseña)."
        return
    fi
    echo "Logos en $LOGO_DESTINO/${prefijo}*.svg"
    if gsettings list-schemas | grep -qx $LOGO_ESQUEMA; then
        if [[ $blanco == blanco ]]; then
            poner $LOGO_ESQUEMA logo-file "$LOGO_DESTINO/${prefijo}darkbackground.svg"   # tema claro: letras blancas
        else
            poner $LOGO_ESQUEMA logo-file "$LOGO_DESTINO/${prefijo}lightbackground.svg"  # tema claro: letras oscuras
        fi
        poner $LOGO_ESQUEMA logo-file-dark "$LOGO_DESTINO/${prefijo}darkbackground.svg"
        poner $LOGO_ESQUEMA logo-always-visible true   # en el escritorio, no solo en Actividades
    else
        fallo "No existe el esquema $LOGO_ESQUEMA (¿falta $paquete?)"
    fi
    activar_extension "$paquete" "$uuid"
    if [[ $blanco == blanco ]]; then
        echo "Logo $nombre puesto en el fondo de todos los escritorios (el blanco con los dos temas)."
    else
        echo "Logo $nombre puesto en el fondo de todos los escritorios (versión clara con tema claro, oscura con tema oscuro)."
    fi
}

# --logo_fedora (y --reset): volver al logo de Fedora de fábrica (los SVG copiados se quedan)
quitar_logo() {
    gsettings list-schemas | grep -qx $LOGO_ESQUEMA || return 0
    for k in "${LOGO_CLAVES[@]}"; do gsettings reset $LOGO_ESQUEMA $k; done
}

comprobar() {
    local problemas=0 clave p e uuid estado
    echo "Versión: $(gnome-shell --version 2>/dev/null)"

    echo "Claves de configuración:"
    for clave in "${CLAVES[@]}"; do
        gsettings range $clave >/dev/null 2>&1 && continue
        echo "  ✗ No existe: $clave"; problemas=$((problemas+1))
    done
    if ! gsettings list-relocatable-schemas | grep -qx org.gnome.settings-daemon.plugins.media-keys.custom-keybinding; then
        echo "  ✗ No existen los atajos personalizados (custom-keybinding): Super+T no funcionaría"
        problemas=$((problemas+1))
    fi

    echo "Dash to Dock:"
    if ! instalado "$DOCK_PAQUETE"; then
        echo "  · Sin instalar: sus claves se podrán revisar después de instalarla"
    else
        for clave in "${DOCK_AJUSTES[@]%% *}"; do
            gsettings range "$DOCK_ESQUEMA" "$clave" >/dev/null 2>&1 \
                || { echo "  ✗ No existe: $DOCK_ESQUEMA $clave"; problemas=$((problemas+1)); }
        done
    fi

    echo "Logo (--logo, --logo_blue, --logo_white):"
    if ! gsettings list-schemas | grep -qx $LOGO_ESQUEMA; then
        echo "  · Background Logo sin instalar: --logo/--logo_blue/--logo_white la instalarán"
    else
        for clave in "${LOGO_CLAVES[@]}"; do
            gsettings range $LOGO_ESQUEMA $clave >/dev/null 2>&1 \
                || { echo "  ✗ No existe: $LOGO_ESQUEMA $clave"; problemas=$((problemas+1)); }
        done
    fi
    for d in fedora-thinkpad-original fedora-thinkpad-logos; do
        [[ -d $LOGO_DIR/$d ]] || echo "  · No está la carpeta $LOGO_DIR/$d"
    done

    echo "Paquetes:"
    for p in "${PAQUETES[@]}"; do
        instalado "$p" && continue
        if [[ -n $(dnf repoquery -q --available --qf '%{name}\n' "$p" 2>/dev/null) ]]; then
            echo "  · $p: sin instalar, pero disponible (se instalará)"
        else
            echo "  ✗ $p: no está en los repositorios"; problemas=$((problemas+1))
        fi
    done

    echo "Extensiones instaladas:"
    for e in "${EXTENSIONES[@]}"; do
        uuid=${e#* }
        estado=$(gnome-extensions info "$uuid" 2>/dev/null | sed -n 's/^ *State: //p')
        case "$estado" in
            "") ;;   # sin instalar: ya se avisa arriba si no está disponible
            *OUT*DATE*|*ERROR*)
                echo "  ✗ $uuid: $estado (no es compatible con esta versión de GNOME)"; problemas=$((problemas+1)) ;;
        esac
    done

    echo "Terminal:"
    if instalado ptyxis && ! grep -q '^\[Desktop Action new-window\]' /usr/share/applications/org.gnome.Ptyxis.desktop 2>/dev/null; then
        echo "  ✗ Ptyxis ya no tiene la acción 'new-window': Super+T podría no abrir ventanas nuevas"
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
        for clave in "${DOCK_AJUSTES[@]%% *}"; do
            gsettings reset "$DOCK_ESQUEMA" "$clave" 2>/dev/null
        done
        # Quitar solo el atajo Super+T de la lista de atajos personalizados
        lista=$(gsettings get org.gnome.settings-daemon.plugins.media-keys custom-keybindings)
        lista=${lista//"'$TERM_RUTA', "/}
        lista=${lista//", '$TERM_RUTA'"/}
        lista=${lista//"'$TERM_RUTA'"/}
        gsettings set org.gnome.settings-daemon.plugins.media-keys custom-keybindings "$lista"
        for k in name command binding; do gsettings reset "$TERM_ESQUEMA" $k; done
        # Logo de Fedora otra vez (los thinkpad_*.svg se quedan en /usr/share/fedora-logos)
        quitar_logo
        # Borrar xdg-terminals.list solo si lo creó este script (contenido sin tocar)
        [[ -f $TERM_LISTA && "$(cat "$TERM_LISTA")" == "$TERM_ENTRADA" ]] && rm "$TERM_LISTA"
        echo "Listo: teclado, atajos y extensiones activas restaurados a los valores de fábrica."
        if (( ! full )); then
            echo "(Las extensiones siguen instaladas, solo se desactivan. Para quitarlas: --reset full)"
            exit 0
        fi
        # --reset full: desinstalar las extensiones de la lista EXTENSIONES,
        # la app Extensiones y xdg-terminal-exec (no vienen de serie en Fedora Workstation: los instala
        # este script). Se queda Background Logo (de serie).
        # El comando gnome-extensions es de gnome-shell: no se toca.
        quitar=()
        for p in gnome-extensions-app xdg-terminal-exec; do
            instalado "$p" && quitar+=("$p")
        done
        for e in "${EXTENSIONES[@]}"; do
            instalado "${e%% *}" && quitar+=("${e%% *}")
        done
        if (( ${#quitar[@]} )); then
            echo "Desinstalando: ${quitar[*]}"
            sudo dnf remove -y "${quitar[@]}" || fallo "No se pudieron desinstalar: ${quitar[*]}"
        fi
        if (( ${#FALLOS[@]} )); then
            echo; echo "Terminado con ${#FALLOS[@]} problema(s):"; printf '  - %s\n' "${FALLOS[@]}"; exit 1
        fi
        echo "Extensiones, app Extensiones y xdg-terminal-exec desinstalados. Cierra sesión y vuelve a entrar para que desaparezcan del todo."
        exit 0
        ;;
    --comprobar)
        comprobar
        exit $?
        ;;
    --logo_fedora|--logo-fedora)
        quitar_logo
        echo "Logo de Fedora de fábrica otra vez en el fondo."
        exit 0
        ;;
    --logo|--logo_blue|--logo-blue|--logo_white|--logo-white)
        if [[ $1 == --logo ]]; then
            poner_logo "$LOGO_DIR/fedora-thinkpad-original" thinkpad_ "ThinkPad original"
        elif [[ $1 == --logo_white || $1 == --logo-white ]]; then
            poner_logo "$LOGO_DIR/fedora-thinkpad-original" thinkpad_ "ThinkPad blanco" blanco
        else
            poner_logo "$LOGO_DIR/fedora-thinkpad-logos" thinkpad_blue_ "ThinkPad azul"
        fi
        if (( ${#FALLOS[@]} )); then
            echo; echo "Terminado con ${#FALLOS[@]} problema(s):"; printf '  - %s\n' "${FALLOS[@]}"; exit 1
        fi
        exit 0
        ;;
    "")
        ;;
    *)
        echo "Opción desconocida: $1"
        echo "Uso: $0 [--reset [full] | --comprobar | --logo | --logo_blue | --logo_white | --logo_fedora]"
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
poner org.gnome.shell.keybindings toggle-message-tray "['<Super>v']"         # libera Super+M (Super+V sigue abriendo las notificaciones)
poner org.gnome.desktop.wm.keybindings minimize "['<Super>m']"               # minimizar: Super+H -> Super+M
poner org.gnome.desktop.wm.keybindings show-desktop "['<Super><Shift>m']"    # minimizar todas (mostrar escritorio); de fábrica sin atajo
poner org.gnome.settings-daemon.plugins.media-keys screensaver "['<Control><Alt>l']"  # bloquear: Super+L -> Ctrl+Alt+L

poner org.gnome.mutter.keybindings toggle-tiled-left "['<Super>h']"
poner org.gnome.mutter.keybindings toggle-tiled-right "['<Super>l']"
poner org.gnome.desktop.wm.keybindings maximize "['<Super>k']"
poner org.gnome.desktop.wm.keybindings unmaximize "['<Super>j', '<Alt>F5']"
echo "Ventanas: Super+H/L mitades, Super+K maximizar, Super+J restaurar."
echo "Minimizar: Super+M; todas: Super+Shift+M. Bloquear pantalla: Ctrl+Alt+L."

# --- Super+Shift+H/J/K/L igual que Super+Alt+flechas (las flechas se mantienen) ---
poner org.gnome.desktop.wm.keybindings switch-to-workspace-left "['<Super>Page_Up', '<Super>KP_Prior', '<Super><Alt>Left', '<Control><Alt>Left', '<Super><Shift>h']"
poner org.gnome.desktop.wm.keybindings switch-to-workspace-right "['<Super>Page_Down', '<Super>KP_Next', '<Super><Alt>Right', '<Control><Alt>Right', '<Super><Shift>l']"
poner org.gnome.shell.keybindings shift-overview-up "['<Super><Alt>Up', '<Super><Shift>k']"
poner org.gnome.shell.keybindings shift-overview-down "['<Super><Alt>Down', '<Super><Shift>j']"
echo "Super+Shift+H/L: escritorio anterior/siguiente. Super+Shift+K/J: como Super+Alt+arriba/abajo."

# --- Ctrl+Super+H/L: mover la ventana al escritorio anterior/siguiente ---
poner org.gnome.desktop.wm.keybindings move-to-workspace-left "['<Super><Shift>Page_Up', '<Super><Shift>KP_Prior', '<Super><Shift><Alt>Left', '<Control><Shift><Alt>Left', '<Control><Super>h']"
poner org.gnome.desktop.wm.keybindings move-to-workspace-right "['<Super><Shift>Page_Down', '<Super><Shift>KP_Next', '<Super><Shift><Alt>Right', '<Control><Shift><Alt>Right', '<Control><Super>l']"
echo "Ctrl+Super+H/L: mover la ventana al escritorio anterior/siguiente."

# --- Super+Q cierra la ventana (Alt+F4 se mantiene) ---
poner org.gnome.desktop.wm.keybindings close "['<Super>q', '<Alt>F4']"
echo "Super+Q: cerrar ventana (Alt+F4 sigue funcionando)."

# --- Super+Tab: ventana a ventana, sin agrupar por aplicación; Alt+Tab: aplicaciones agrupadas ---
# (Super+Tab solo muestra las del escritorio actual: org.gnome.shell.window-switcher current-workspace-only, true de fábrica)
poner org.gnome.desktop.wm.keybindings switch-windows "['<Super>Tab']"
poner org.gnome.desktop.wm.keybindings switch-windows-backward "['<Shift><Super>Tab']"
poner org.gnome.desktop.wm.keybindings switch-applications "['<Alt>Tab']"
poner org.gnome.desktop.wm.keybindings switch-applications-backward "['<Shift><Alt>Tab']"
echo "Super+Tab: cambiar entre ventanas sueltas; Alt+Tab: entre aplicaciones (agrupadas)."

# --- Paquetes (extensiones, app Extensiones, xdg-terminal-exec) ---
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

for e in "${EXTENSIONES[@]}"; do
    activar_extension "${e%% *}" "${e#* }"
done

configurar_dock

# --- Super+T: abrir la terminal por defecto ---
instalado xdg-terminal-exec || fallo "Super+T no abrirá nada: falta xdg-terminal-exec"
poner "$TERM_ESQUEMA" name "Terminal"
poner "$TERM_ESQUEMA" command "xdg-terminal-exec"
poner "$TERM_ESQUEMA" binding "<Super>t"
lista=$(gsettings get org.gnome.settings-daemon.plugins.media-keys custom-keybindings)
if [[ "$lista" != *"'$TERM_RUTA'"* ]]; then
    if [[ "$lista" == "@as []" || "$lista" == "[]" ]]; then
        poner org.gnome.settings-daemon.plugins.media-keys custom-keybindings "['$TERM_RUTA']"
    else
        poner org.gnome.settings-daemon.plugins.media-keys custom-keybindings "${lista%]}, '$TERM_RUTA']"
    fi
fi
# Ptyxis solo trae al frente su ventana si se lanza sin argumentos: pedir ventana nueva.
# No se pisa el archivo si ya existe (por si se eligió otra terminal a mano).
if [[ ! -f $TERM_LISTA ]] && instalado ptyxis; then
    mkdir -p ~/.config
    echo "$TERM_ENTRADA" > "$TERM_LISTA"
fi
echo "Super+T: abrir una ventana nueva de la terminal por defecto (xdg-terminal-exec)."

echo "Si alguna extensión recién instalada no aparece, cierra sesión y vuelve a entrar."

# --- Resumen ---
echo
if (( ${#FALLOS[@]} )); then
    echo "Terminado con ${#FALLOS[@]} problema(s):"
    printf '  - %s\n' "${FALLOS[@]}"
    echo "Para más detalle: ./retoques.sh --comprobar"
    exit 1
fi
echo "Terminado: todo aplicado sin errores."
