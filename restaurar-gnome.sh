#!/bin/bash
# restaurar-gnome.sh: deja GNOME en Fedora como lo tengo, todo en un solo archivo.
#
#   ./restaurar-gnome.sh                 instala lo que falte y aplica atajos, Alacritty, tmux y preferencias
#   ./restaurar-gnome.sh --limpio        antes de eso, devuelve GNOME a fábrica (borra /org/gnome/ de dconf)
#   ./restaurar-gnome.sh --comprobar     no cambia nada: dice qué falta o es distinto
#   ./restaurar-gnome.sh --reset         solo devuelve los atajos y Bloq Mayús a los de fábrica
#   ./restaurar-gnome.sh snapshots   [--comprobar | --quitar]  snapshots con cada dnf
#
# Sin sudo: pide la contraseña solo cuando hace falta. Se puede ejecutar varias veces.
# Lo que se sobrescribe se copia antes en ~/restaurar-gnome-copias/FECHA/
# (volver atrás: dconf load / < ~/restaurar-gnome-copias/FECHA/dconf.ini)

if (( EUID == 0 )); then
    echo "No lo ejecutes con sudo: cambiaría la configuración de root, no la tuya."
    exit 1
fi

# GNOME, lo que abren los atajos y las extensiones activas. wl-clipboard: tmux copia con wl-copy.
PAQUETES=(gnome-shell gdm gnome-control-center nautilus gnome-text-editor
          alacritty tmux wl-clipboard
          gnome-shell-extension-appindicator
          gnome-shell-extension-background-logo
          gnome-shell-extension-launch-new-instance)

# --- Datos: atajos, preferencias y archivos ---
atajos() { cat <<'FIN_DATOS'
[org/gnome/settings-daemon/plugins/media-keys]
control-center=['<Super>comma']
custom-keybindings=['/org/gnome/settings-daemon/plugins/media-keys/custom-keybindings/retoques-terminal/', '/org/gnome/settings-daemon/plugins/media-keys/custom-keybindings/retoques-nautilus/', '/org/gnome/settings-daemon/plugins/media-keys/custom-keybindings/retoques-editor/']
rotate-video-lock-static=['XF86RotationLockToggle']
screensaver=['<Control><Alt>l']
www=['<Super>b']

[org/gnome/settings-daemon/plugins/media-keys/custom-keybindings/retoques-editor]
binding='<Super>n'
command='gnome-text-editor --new-window'
name='Editor de texto (nueva ventana)'

[org/gnome/settings-daemon/plugins/media-keys/custom-keybindings/retoques-nautilus]
binding='<Super>e'
command='nautilus --new-window'
name='Archivos (nueva ventana)'

[org/gnome/settings-daemon/plugins/media-keys/custom-keybindings/retoques-terminal]
binding='<Super>t'
command='alacritty'
name='Terminal'

[org/gnome/desktop/wm/keybindings]
close=['<Shift><Super>q', '<Alt>F4']
maximize=['<Super>k']
minimize=['<Super>m']
move-to-monitor-down=['<Super><Shift>Down']
move-to-monitor-up=['<Super><Shift>Up']
move-to-workspace-1=['<Super><Shift>Home', '<Super><Shift>1']
move-to-workspace-2=['<Super><Shift>2']
move-to-workspace-3=['<Super><Shift>3']
move-to-workspace-4=['<Super><Shift>4']
move-to-workspace-5=['<Super><Shift>5']
move-to-workspace-6=['<Super><Shift>6']
move-to-workspace-7=['<Super><Shift>7']
move-to-workspace-8=['<Super><Shift>8']
move-to-workspace-9=['<Super><Shift>9']
move-to-workspace-left=['<Super><Shift>Page_Up', '<Super><Shift>KP_Prior', '<Super><Shift><Alt>Left', '<Control><Shift><Alt>Left', '<Super><Shift>h']
move-to-workspace-right=['<Super><Shift>Page_Down', '<Super><Shift>KP_Next', '<Super><Shift><Alt>Right', '<Control><Shift><Alt>Right', '<Super><Shift>l']
show-desktop=['<Super><Shift>m']
switch-applications=['<Alt>Tab']
switch-applications-backward=['<Shift><Alt>Tab']
switch-input-source=@as []
switch-input-source-backward=@as []
switch-to-workspace-1=['<Super>Home', '<Super>1']
switch-to-workspace-2=['<Super>2']
switch-to-workspace-3=['<Super>3']
switch-to-workspace-4=['<Super>4']
switch-to-workspace-5=['<Super>5']
switch-to-workspace-6=['<Super>6']
switch-to-workspace-7=['<Super>7']
switch-to-workspace-8=['<Super>8']
switch-to-workspace-9=['<Super>9']
switch-to-workspace-left=['<Super>Page_Up', '<Super>KP_Prior', '<Super><Alt>Left', '<Control><Alt>Left', '<Control><Super>h']
switch-to-workspace-right=['<Super>Page_Down', '<Super>KP_Next', '<Super><Alt>Right', '<Control><Alt>Right', '<Control><Super>l']
switch-windows=['<Super>Tab']
switch-windows-backward=['<Shift><Super>Tab']
toggle-maximized=['<Super>f', '<Alt>F10']
unmaximize=['<Super>j', '<Alt>F5']

[org/gnome/shell/keybindings]
focus-active-notification=@as []
shift-overview-down=['<Super><Alt>Down', '<Super><Shift>j']
shift-overview-up=['<Super><Alt>Up', '<Super><Shift>k']
switch-to-application-1=@as []
switch-to-application-2=@as []
switch-to-application-3=@as []
switch-to-application-4=@as []
switch-to-application-5=@as []
switch-to-application-6=@as []
switch-to-application-7=@as []
switch-to-application-8=@as []
switch-to-application-9=@as []
toggle-message-tray=['<Super>v', '<Super>o']
toggle-quick-settings=['<Super>s']

[org/gnome/mutter/keybindings]
toggle-tiled-left=['<Super>h']
toggle-tiled-right=['<Super>l']
FIN_DATOS
}

preferencias() { cat <<'FIN_DATOS'
[org/gnome/desktop/input-sources]
sources=[('xkb', 'us+intl')]
xkb-options=['ctrl:nocaps']

[org/gnome/desktop/interface]
clock-format='12h'
clock-show-date=true
color-scheme='default'

[org/gnome/desktop/calendar]
show-weekdate=false

[org/gnome/desktop/datetime]
automatic-timezone=true

[org/gnome/desktop/privacy]
report-technical-problems=false

[org/gnome/desktop/wm/preferences]
num-workspaces=4

[org/gnome/mutter]
dynamic-workspaces=true
edge-tiling=true
focus-change-on-pointer-rest=true

[org/gnome/shell]
favorite-apps=['org.mozilla.firefox.desktop', 'Alacritty.desktop', 'org.gnome.TextEditor.desktop', 'org.gnome.Nautilus.desktop', 'dev.zed.Zed.desktop', 'org.gnome.Calendar.desktop', 'org.gnome.Software.desktop', 'org.gnome.Calculator.desktop']
enabled-extensions=['background-logo@fedorahosted.org', 'launch-new-instance@gnome-shell-extensions.gcampax.github.com', 'appindicatorsupport@rgcjonas.gmail.com']
disabled-extensions=['user-theme@gnome-shell-extensions.gcampax.github.com', 'window-list@gnome-shell-extensions.gcampax.github.com', 'apps-menu@gnome-shell-extensions.gcampax.github.com', 'dash-to-dock@micxgx.gmail.com', 'places-menu@gnome-shell-extensions.gcampax.github.com']
disable-user-extensions=false

[org/gnome/shell/extensions/background-logo]
logo-always-visible=true
logo-position='bottom-right'

[org/gtk/gtk4/settings/file-chooser]
show-hidden=true
sort-directories-first=false
view-type='list'

[system/locale]
region='es_CR.UTF-8'
FIN_DATOS
}

alacritty_toml() { cat <<'FIN_DATOS'
[general]
import = [
  "~/.config/alacritty/gnome-dark.toml"
]

[window]
decorations_theme_variant = "Dark"
decorations = "Full"
padding = { x = 12, y = 12 }
opacity = 1.0

[scrolling]
history = 3023

[cursor]
style = { shape = "Block", blinking = "On" }
blink_interval = 500
unfocused_hollow = true

[mouse]
hide_when_typing = true

[selection]
save_to_clipboard = false

[bell]
duration = 0

[keyboard]
bindings = [
  { key = "C",       mods = "Control|Shift", action = "Copy"  },
  { key = "V",       mods = "Control|Shift", action = "Paste" },
  { key = "N",       mods = "Control|Shift", action = "SpawnNewInstance" },
  { key = "Equals",  mods = "Control|Shift", action = "IncreaseFontSize" },
  { key = "Minus",   mods = "Control",       action = "DecreaseFontSize" },
  { key = "Key0",    mods = "Control",       action = "ResetFontSize"    },
  { key = "Enter",   mods = "Shift",         chars = "\n" },
]

[terminal.shell]
program = "/bin/bash"
args = ["-l","-c","tmux attach || tmux"]
FIN_DATOS
}

alacritty_colores() { cat <<'FIN_DATOS'
[colors.primary]
background = "#1d1d20"
foreground = "#ffffff"

[colors.normal]
black   = "#241f31"
red     = "#c01c28"
green   = "#2ec27e"
yellow  = "#f5c211"
blue    = "#1e78e4"
magenta = "#9841bb"
cyan    = "#0ab9dc"
white   = "#c0bfbc"

[colors.bright]
black   = "#5e5c64"
red     = "#ed333b"
green   = "#57e389"
yellow  = "#f8e45c"
blue    = "#51a1ff"
magenta = "#c061cb"
cyan    = "#4fd2fd"
white   = "#f6f5f4"
FIN_DATOS
}

tmux_conf() { cat <<'FIN_DATOS'
# Prefijo: Ctrl+espacio
unbind C-b
set -g prefix C-Space
bind C-Space send-prefix

# Esc sin retraso y colores correctos en Vim/Helix
set -sg escape-time 0
set -g focus-events on
set -g default-terminal "tmux-256color"
set -as terminal-features ",*:RGB"

# Comodidad
set -g mouse on
set -g history-limit 50000
set -g base-index 1
setw -g pane-base-index 1
set -g renumber-windows on

# Moverse entre paneles
bind h select-pane -L
bind j select-pane -D
bind k select-pane -U
bind l select-pane -R

# Redimensionar (se puede repetir sin prefijo)
bind -r H resize-pane -L 5
bind -r J resize-pane -D 5
bind -r K resize-pane -U 5
bind -r L resize-pane -R 5

# Dividir y crear ventanas en el directorio actual
bind v split-window -h -c "#{pane_current_path}"
bind - split-window -v -c "#{pane_current_path}"
bind c new-window -c "#{pane_current_path}"
bind Tab last-window

# Copiar como en Vim (al portapapeles de Wayland)
setw -g mode-keys vi
set -g set-clipboard on
bind -T copy-mode-vi v send -X begin-selection
bind -T copy-mode-vi C-v send -X rectangle-toggle
bind -T copy-mode-vi y send -X copy-pipe-and-cancel "wl-copy"

# Recargar la configuración
bind r source-file ~/.tmux.conf \; display "Config recargada"

# Repartir el espacio al abrir o cerrar paneles
set-hook -g after-split-window 'select-layout -E'
set-hook -g after-kill-pane 'select-layout -E'
set-hook -g pane-exited 'select-layout -E'
FIN_DATOS
}

terminal_env() { echo 'TERMINAL=alacritty'; }

# "función destino"; los colores van antes que el archivo que los importa
ARCHIVOS=("alacritty_colores .config/alacritty/gnome-dark.toml"
          "alacritty_toml .config/alacritty/alacritty.toml"
          "tmux_conf .tmux.conf"
          "terminal_env .config/environment.d/50-terminal.conf")

# --- Utilidades ---
FALLOS=()
fallo() { FALLOS+=("$1"); echo "  ✗ $1"; }
paso()  { printf '\n==> %s\n' "$*"; }
instalado() { rpm -q "$1" >/dev/null 2>&1; }
COPIAS=~/restaurar-gnome-copias/$(date +%Y%m%d-%H%M%S)
LISTA=/org/gnome/settings-daemon/plugins/media-keys/custom-keybindings

copiar_dconf() {
    mkdir -p "$COPIAS" && dconf dump / > "$COPIAS/dconf.ini" && [[ -f $COPIAS/dconf.ini ]] \
        || { echo "No se pudo guardar la copia de dconf: no se cambia nada."; exit 1; }
    echo "Copia de la configuración actual: $COPIAS/dconf.ini"
}

# "ruta<TAB>valor" de cada clave de un volcado de dconf
claves() {
    local l sec=
    while IFS= read -r l; do
        if [[ $l == \[*\] ]]; then sec=${l:1:-1}
        elif [[ $l == *=* ]]; then printf '/%s/%s\t%s\n' "$sec" "${l%%=*}" "${l#*=}"; fi
    done
}

# Cargar los atajos conservando otros atajos personalizados que ya hubiera
cargar_atajos() {
    local antes ruta ahora
    antes=$(dconf read $LISTA)
    atajos | dconf load / || { fallo "No se pudieron cargar los atajos"; return; }
    while IFS= read -r ruta; do
        ahora=$(dconf read $LISTA)
        [[ $ahora == *"$ruta"* ]] || dconf write $LISTA "${ahora%]}, $ruta]" || fallo "No se pudo conservar el atajo $ruta"
    done < <(grep -oE "'[^']+'" <<<"$antes")
}

terminar() {
    echo
    if (( ${#FALLOS[@]} )); then
        echo "Terminado con ${#FALLOS[@]} problema(s):"; printf '  - %s\n' "${FALLOS[@]}"; exit 1
    fi
    echo "$1"; exit 0
}

# --- Acciones ---
restaurar() {
    local limpio=$1 p faltan=() a f destino tmp
    paso "Paquetes"
    for p in "${PAQUETES[@]}"; do instalado "$p" || faltan+=("$p"); done
    if (( ${#faltan[@]} )); then
        echo "Instalando: ${faltan[*]}"
        if ! sudo dnf install -y "${faltan[@]}"; then
            echo "Falló la instalación conjunta; probando uno por uno..."
            for p in "${faltan[@]}"; do sudo dnf install -y "$p" || fallo "No se pudo instalar $p"; done
        fi
    else
        echo "Todo instalado."
    fi
    if instalado gdm && ! systemctl is-enabled --quiet gdm.service; then
        echo "Activando GDM como pantalla de inicio de sesión (sustituye a la actual)."
        sudo systemctl enable --force gdm.service && sudo systemctl set-default graphical.target \
            || fallo "No se pudo activar GDM"
    fi

    paso "GNOME"
    copiar_dconf
    if (( limpio )); then
        dconf reset -f /org/gnome/ && echo "GNOME devuelto a fábrica." || fallo "No se pudo devolver GNOME a fábrica"
    fi
    cargar_atajos
    preferencias | dconf load / || fallo "No se pudieron cargar las preferencias"
    echo "Atajos y preferencias aplicados."

    paso "Alacritty y tmux"
    for a in "${ARCHIVOS[@]}"; do
        read -r f destino <<<"$a"
        if cmp -s <($f) "$HOME/$destino"; then echo "  = ~/$destino"; continue; fi
        if [[ -e $HOME/$destino ]]; then
            mkdir -p "$COPIAS/$(dirname "$destino")" && cp -L "$HOME/$destino" "$COPIAS/$destino" \
                || { fallo "Sin copia de ~/$destino: no se toca"; continue; }
        fi
        mkdir -p "$(dirname "$HOME/$destino")" && $f > "$HOME/$destino" \
            && echo "  ✓ ~/$destino" || fallo "No se pudo escribir ~/$destino"
    done
    terminar "Listo. Cierra sesión y vuelve a entrar para que se cargue todo."
}

comprobar() {
    local p ruta valor esquema a f destino mal=0
    echo "$(gnome-shell --version 2>/dev/null)"
    echo "Paquetes:"
    for p in "${PAQUETES[@]}"; do
        instalado "$p" || { echo "  · $p: sin instalar"; mal=$((mal+1)); }
    done
    echo "Atajos y preferencias:"
    while IFS=$'\t' read -r ruta valor; do
        # ¿Sigue existiendo la clave en esta versión de GNOME?
        esquema=${ruta#/}; esquema=${esquema%/*}; esquema=${esquema//\//.}
        if [[ $ruta == /org/gnome/* && $ruta != */custom-keybindings/* && $ruta != */extensions/* ]] \
           && ! gsettings range "$esquema" "${ruta##*/}" >/dev/null 2>&1; then
            echo "  ✗ Ya no existe: $ruta"; mal=$((mal+1))
        elif [[ $ruta == "$LISTA" ]]; then
            # Vale tener más atajos personalizados: solo se exige que estén los nuestros
            while IFS= read -r p; do
                [[ $(dconf read $LISTA) == *"$p"* ]] || { echo "  · Falta el atajo: $p"; mal=$((mal+1)); }
            done < <(grep -oE "'[^']+'" <<<"$valor")
        elif [[ $(dconf read "$ruta") != "$valor" ]]; then
            echo "  · Distinto: $ruta"; mal=$((mal+1))
        fi
    done < <({ atajos; echo; preferencias; } | claves)
    echo "Archivos:"
    for a in "${ARCHIVOS[@]}"; do
        read -r f destino <<<"$a"
        cmp -s <($f) "$HOME/$destino" || { echo "  · Falta o es distinto: ~/$destino"; mal=$((mal+1)); }
    done
    echo
    (( mal )) && { echo "$mal diferencia(s)."; exit 1; }
    echo "Todo está como en el script."; exit 0
}

reset_atajos() {
    local r
    copiar_dconf
    for r in settings-daemon/plugins/media-keys desktop/wm/keybindings shell/keybindings mutter/keybindings; do
        dconf reset -f /org/gnome/$r/ || fallo "No se pudo restablecer $r"
    done
    dconf reset /org/gnome/desktop/input-sources/xkb-options || fallo "No se pudo restablecer Bloq Mayús"
    terminar "Atajos y Bloq Mayús como de fábrica (también los personalizados)."
}

# ===== snapshots (antes snapshots.sh) =====
cmd_snapshots() (
# Snapshots del sistema (/) con snapper antes y después de cada transacción de dnf
# (install, update/upgrade, remove...). Solo si / es btrfs (lo normal en Fedora).
# Uso:
#   ./restaurar-gnome.sh snapshots              instala snapper + Btrfs Assistant y lo deja configurado
#   ./restaurar-gnome.sh snapshots --comprobar  no cambia nada: dice qué está listo y qué falta
#   ./restaurar-gnome.sh snapshots --quitar     deja de hacer snapshots con dnf y apaga la limpieza automática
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
VALORES=(TIMELINE_CREATE=no)   # sin snapshots cada hora; se conservan 50 (NUMBER_LIMIT, de fábrica)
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
    # Valores propios (el resto es la plantilla de snapper)
    $SUDO snapper -c root set-config "${VALORES[@]}" || fallo "No se pudo ajustar la config 'root': ${VALORES[*]}"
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
    echo "  · Valores ${VALORES[*]}: no se revisan sin sudo (ver: sudo snapper -c root get-config)"
    if accion_al_dia; then echo "  ✓ $ACCION"
    else echo "  · $ACCION falta o es distinta (se escribirá)"; pendientes=$((pendientes+1)); fi
    if timer_activo; then echo "  ✓ $TIMER activo"
    else echo "  · $TIMER sin activar (se activará)"; pendientes=$((pendientes+1)); fi
    echo
    (( ${#FALLOS[@]} )) && terminar
    if (( pendientes )); then
        echo "Falta configurar $pendientes cosa(s): ejecuta ./restaurar-gnome.sh snapshots"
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
        echo "Uso: ./restaurar-gnome.sh snapshots [--comprobar | --quitar]"
        exit 2
        ;;
esac
)

# ===== Principal =====
uso() { sed -n '2,/^$/{/^#/s/^# \{0,1\}//p}' "$0"; }

orden=${1:-}
(( $# )) && shift
case "$orden" in
    snapshots)   cmd_snapshots "$@"; exit $? ;;
esac
(( $# )) && { echo "Sobran argumentos: $*"; uso; exit 2; }
case "$orden" in
    "")          restaurar 0 ;;
    --limpio)    restaurar 1 ;;
    --comprobar) comprobar ;;
    --reset)     reset_atajos ;;
    -h|--help|--ayuda) uso ;;
    *) echo "Opción desconocida: $orden"; uso; exit 2 ;;
esac
