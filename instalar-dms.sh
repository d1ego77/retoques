#!/usr/bin/env bash
# =============================================================================
#  instalar-dms.sh — Instala DMS (Dux Modular Shell) + niri + greeter en Fedora
#
#  Pensado para una Fedora recién instalada (p. ej. Fedora Everything /
#  "network install" mínima). Reproduce lo que se hizo en la VM de pruebas
#  (fedora-unkno-2 en GNOME Boxes) y las configuraciones que se vayan
#  añadiendo después.
#
#  Uso:   bash instalar-dms.sh          (como tu usuario normal, NO como root)
#  Log:   ~/dms-setup/instalar-dms.log
#
#  Historial de cambios (se va actualizando):
#   2026-12-17  Versión inicial: repos COPR, paquetes, config DMS/niri,
#               greeter greetd + dms-greeter, comprobación de GPU/3D.
#   2026-12-17  VM: spice-vdagent (resolución automática) + escala 2.
#   2026-12-17  Firefox.
#   2026-12-17  Paquetes base: portal GNOME, gnome-keyring, Nautilus, gvfs,
#               fuentes, tuned-ppd, wl-clipboard, brightnessctl, adw-gtk3,
#               visores, Flatpak/Flathub, RPM Fusion + códecs.
#   2026-12-17  Atajo Mod+B → Firefox.
#   2026-12-17  Apps, flatpaks y herramientas de desarrollo del equipo actual.
# =============================================================================
set -Eeuo pipefail

LOG_DIR="$HOME/dms-setup"
LOG="$LOG_DIR/instalar-dms.log"
mkdir -p "$LOG_DIR"
exec > >(tee -a "$LOG") 2>&1

paso()  { printf '\n\033[1;34m==> %s\033[0m\n' "$*"; }
aviso() { printf '\033[1;33m[!] %s\033[0m\n' "$*"; }
error() { printf '\033[1;31m[x] %s\033[0m\n' "$*"; }
trap 'error "Falló en la línea $LINENO: $BASH_COMMAND (ver $LOG)"' ERR

# ---------------------------------------------------------------------------
# 0. Comprobaciones previas
# ---------------------------------------------------------------------------
paso "Comprobaciones previas"
if [[ $EUID -eq 0 ]]; then
  error "Ejecútalo como tu usuario normal (usará sudo cuando haga falta)."
  exit 1
fi
if ! grep -qi fedora /etc/os-release; then
  error "Este script es para Fedora."
  exit 1
fi
. /etc/os-release
echo "Sistema: $PRETTY_NAME — usuario: $USER"
sudo true   # pide la contraseña una vez (sudo -v falla con NOPASSWD + wheel)
# Mantener sudo vivo mientras corre el script
while true; do sudo -n true; sleep 50; kill -0 "$$" 2>/dev/null || exit; done 2>/dev/null &

# ---------------------------------------------------------------------------
# 1. Repositorios COPR (niri y DMS)
# ---------------------------------------------------------------------------
paso "Instalando herramientas base y activando repositorios COPR"
sudo dnf install -y dnf-plugins-core make libwayland-server golang-bin
sudo dnf copr enable -y yalter/niri
sudo dnf copr enable -y duxlabs/dms
sudo dnf copr enable -y duxlabs/dux-repo

# ---------------------------------------------------------------------------
# 2. Paquetes (mismo orden que en la VM)
# ---------------------------------------------------------------------------
paso "Instalando dependencias de escritorio"
sudo dnf install -y git xdg-desktop-portal-gtk accountsservice xwayland-satellite

paso "Instalando niri (sin dependencias débiles)"
sudo dnf install -y --setopt=install_weak_deps=False niri

paso "Instalando DMS, terminal y extras"
sudo dnf install -y dms ghostty matugen dux-greeter dux-search dux-calendar

paso "Instalando aplicaciones"
sudo dnf install -y firefox

paso "Instalando paquetes base del escritorio"
PAQUETES_BASE=(
  # Portal GNOME: compartir pantalla y diálogos de archivo en niri
  xdg-desktop-portal-gnome
  # Llavero: guardar contraseñas de apps/Firefox
  gnome-keyring
  # Explorador de archivos + papelera, USB, teléfonos (MTP), red
  nautilus gvfs gvfs-mtp
  # Fuentes y emojis (DMS usa Fira Code como monoespaciada)
  google-noto-sans-fonts google-noto-emoji-fonts fira-code-fonts
  # Perfiles de energía (ahorro/rendimiento) desde DMS
  tuned-ppd
  # Portapapeles en terminal (Wayland) y brillo de pantalla
  wl-clipboard brightnessctl
  # Tema GTK3 que sigue los colores de DMS
  adw-gtk3-theme
  # Visor de imágenes, PDF, video y comprimidos
  loupe evince mpv file-roller
  # Flatpak
  flatpak
)
sudo dnf install -y "${PAQUETES_BASE[@]}"

paso "Instalando aplicaciones de tu equipo actual"
# Sacadas de comparar la Fedora actual (GNOME) con la VM. Se omiten las que
# son parte de GNOME Shell (extensiones, fondos, gnome-control-center...).
# Borra las líneas que no quieras.
MIS_APPS=(
  helix                         # editor en terminal
  gnome-boxes                   # máquinas virtuales
  libreoffice-writer libreoffice-calc libreoffice-impress
  gnome-calculator gnome-text-editor gnome-disk-utility baobab
  podman toolbox                # contenedores
  gamemode retroarch            # juegos
  mediawriter                   # crear USB booteables
  samba-client nvme-cli
)
sudo dnf install -y "${MIS_APPS[@]}"

paso "Activando servicios del escritorio"
sudo systemctl enable --now tuned tuned-ppd || aviso "No se pudo activar tuned-ppd"
systemctl --user enable gnome-keyring-daemon.socket || aviso "No se pudo activar gnome-keyring"
xdg-mime default org.gnome.Nautilus.desktop inode/directory || true

paso "Flathub"
sudo flatpak remote-add --if-not-exists flathub https://dl.flathub.org/repo/flathub.flatpakrepo
# Flatpaks que usas hoy (sin los que solo sirven en GNOME: Extensions, Dynamic Wallpaper)
MIS_FLATPAKS=(
  com.github.tchx84.Flatseal
  com.spotify.Client
  io.github.justinrdonnelly.bouncer
  io.github.kolunmi.Bazaar
  net.nokyan.Resources
  org.gnome.World.Secrets
  org.gnome.dspy
  org.localsend.localsend_app
)
sudo flatpak install -y --noninteractive flathub "${MIS_FLATPAKS[@]}" || aviso "Algún flatpak no se pudo instalar"

paso "Herramientas de desarrollo (Rust, Zed, Claude Code)"
if ! command -v rustup &>/dev/null; then
  curl --proto '=https' --tlsv1.2 -sSf https://sh.rustup.rs | sh -s -- -y --no-modify-path \
    || aviso "No se pudo instalar rustup"
fi
command -v zed    &>/dev/null || curl -fsSL https://zed.dev/install.sh | sh || aviso "No se pudo instalar Zed"
command -v claude &>/dev/null || curl -fsSL https://claude.ai/install.sh | bash || aviso "No se pudo instalar Claude Code"

paso "RPM Fusion + códecs multimedia"
sudo dnf install -y \
  "https://mirrors.rpmfusion.org/free/fedora/rpmfusion-free-release-$(rpm -E %fedora).noarch.rpm" \
  "https://mirrors.rpmfusion.org/nonfree/fedora/rpmfusion-nonfree-release-$(rpm -E %fedora).noarch.rpm"
sudo dnf swap -y ffmpeg-free ffmpeg --allowerasing
# En la network install el grupo no viene instalado: hay que usar "install", no "update"
sudo dnf group install -y multimedia --setopt=install_weak_deps=False --exclude=PackageKit-gstreamer-plugin || aviso "No se pudo instalar el grupo multimedia"
# Aceleración de video por hardware en GPUs Intel (no aplica en VM)
if lspci | grep -Eqi 'VGA.*Intel|Display.*Intel'; then
  sudo dnf install -y intel-media-driver || aviso "No se pudo instalar intel-media-driver"
fi

# Drivers gráficos (normalmente ya vienen; se asegura por si la instalación es mínima)
sudo dnf install -y mesa-dri-drivers mesa-libEGL mesa-libgbm mesa-vulkan-drivers

# ---------------------------------------------------------------------------
# 3. Configuración de usuario de DMS + niri + ghostty
#    (genera ~/.config/niri/config.kdl, ~/.config/niri/dms/*, ghostty,
#     environment.d y los servicios de usuario dms/dsearch)
# ---------------------------------------------------------------------------
paso "Desplegando configuración de DMS para niri"
dms setup headless --compositor niri --terminal ghostty --skip-existing

paso "Atajos de teclado propios"
# Mod+B abre Firefox (se guarda en ~/.config/niri/dms/binds.kdl vía DMS)
dms keybinds set niri Mod+B "spawn firefox" --desc "Open Firefox"

paso "Activando servicios de usuario"
systemctl --user daemon-reload || true
systemctl --user enable dms.service    || aviso "No se pudo activar dms.service"
systemctl --user enable dsearch.service || aviso "No se pudo activar dsearch.service"

# ---------------------------------------------------------------------------
# 4. Pantalla de login: greetd + dms-greeter sobre niri
# ---------------------------------------------------------------------------
paso "Instalando y activando el greeter (greetd + dms-greeter)"
# Desactivar otros gestores de login si existieran
for dm in gdm sddm lightdm lxdm; do
  if systemctl list-unit-files "$dm.service" &>/dev/null && systemctl is-enabled "$dm.service" &>/dev/null; then
    aviso "Desactivando $dm"
    sudo systemctl disable "$dm.service"
  fi
done
dms-greeter install -y --compositor niri
dms-greeter sync || aviso "dms-greeter sync falló (se puede repetir tras el primer login)"
sudo systemctl enable greetd.service
sudo systemctl set-default graphical.target

# ---------------------------------------------------------------------------
# 5. Comprobación de GPU / aceleración 3D
#    niri NO arranca con renderizado por software (llvmpipe): da
#    "software EGL renderers are skipped" y la pantalla queda en negro.
# ---------------------------------------------------------------------------
paso "Comprobando aceleración gráfica"
virt=$(systemd-detect-virt 2>/dev/null || true)
if [[ -n "$virt" && "$virt" != "none" ]]; then
  aviso "Máquina virtual detectada ($virt)."
  if sudo dmesg 2>/dev/null | grep -q '\[drm\] features: -virgl'; then
    aviso "La GPU virtual NO tiene 3D (virgl). niri no podrá mostrar la interfaz."
    aviso "En el host: apaga la VM, activa '3D acceleration' en Boxes y asegúrate"
    aviso "de que el XML tenga <model type='virtio' device='virtio-vga-gl'> con"
    aviso "<acceleration accel3d='yes'/> y <gl enable='yes'/> en <graphics>."
  fi
else
  echo "Máquina física. GPU(s):"
  lspci -k | grep -EA3 'VGA|3D|Display' || true
  if lspci | grep -qi nvidia; then
    aviso "GPU NVIDIA detectada: para niri conviene el driver propietario"
    aviso "(RPM Fusion: akmod-nvidia) con 'nvidia-drm.modeset=1'."
  fi
fi

# ---------------------------------------------------------------------------
# 6. Configuraciones adicionales
#    (aquí se irán añadiendo los ajustes que hagamos después)
# ---------------------------------------------------------------------------
paso "Configuraciones adicionales"

# 6.1 Solo en VM (GNOME Boxes / SPICE): resolución que sigue a la ventana.
#     La network install no trae spice-vdagent, así que la pantalla se queda
#     en 1280x800. Además su autostart XDG tiene X-systemd-skip=true y niri
#     no lo lanza, por eso se arranca con spawn-at-startup.
#     En hosts con escalado fraccionario (p. ej. 125%) Boxes pide el doble de
#     píxeles, así que se usa escala 2 en la VM para que no se vea diminuto.
if [[ -n "${virt:-}" && "$virt" != "none" ]]; then
  echo "VM: instalando spice-vdagent y ajustando escala"
  sudo dnf install -y spice-vdagent
  sudo systemctl enable --now spice-vdagentd.socket || true
  NIRI_CFG="$HOME/.config/niri/config.kdl"
  if [[ -f "$NIRI_CFG" ]] && ! grep -q 'spice-vdagent' "$NIRI_CFG"; then
    printf '\n// VM (GNOME Boxes): agente SPICE para que la resolución siga a la ventana\nspawn-at-startup "spice-vdagent"\n' >> "$NIRI_CFG"
  fi
  OUT_CFG="$HOME/.config/niri/dms/outputs.kdl"
  if [[ -f "$OUT_CFG" ]]; then
    # Quitar el modo fijo y usar escala 2
    sed -i -e '/^\s*mode "/d' -e 's/^\(\s*\)scale 1$/\1scale 2/' "$OUT_CFG"
  else
    mkdir -p "$(dirname "$OUT_CFG")"
    printf 'output "Virtual-1" {\n    scale 2\n    position x=0 y=0\n}\n' > "$OUT_CFG"
  fi
else
  echo "Máquina física: no se fuerza resolución ni escala (se ajusta desde DMS)."
fi

# ---------------------------------------------------------------------------
# 7. Diagnóstico final
# ---------------------------------------------------------------------------
paso "Diagnóstico de DMS"
dms doctor || true

paso "Listo"
echo "Reinicia para entrar al greeter:  sudo reboot"
echo "Log completo en: $LOG"
