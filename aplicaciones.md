# Mis aplicaciones

Lo que tenía instalado el 22-dic-2026 (Fedora 45, GNOME 51) además de lo que trae Fedora Workstation.
Es un recordatorio para después de reinstalar: nada de esto lo instala un script, salvo lo indicado.

## Ya las instala `restaurar-gnome.sh`

- [ ] Alacritty, tmux, wl-clipboard
- [ ] Extensiones: AppIndicator, Background Logo, Launch New Instance
- [ ] snapper, Btrfs Assistant y `libdnf5-plugin-actions` (con `./restaurar-gnome.sh snapshots`)

## Aplicaciones

| | Aplicación | Para qué | Instalar |
|---|---|---|---|
| [ ] | Zed | Editor de código (está en mi dock) | `curl -f https://zed.dev/install.sh \| sh` |
| [ ] | Helix | Editor en la terminal | `sudo dnf install helix` |
| [ ] | Claude Code | Asistente en la terminal | `curl -fsSL https://claude.ai/install.sh \| bash` |
| [ ] | GitHub CLI | GitHub desde la terminal | `sudo dnf install gh` y luego `gh auth login` |
| [ ] | Steam | Juegos | `sudo dnf install --enable-repo=rpmfusion-nonfree-steam steam` |
| [ ] | RetroArch | Emuladores | `sudo dnf install retroarch` |
| [ ] | Bazaar | Tienda de Flatpak | `flatpak install flathub io.github.kolunmi.Bazaar` |
| [ ] | Extensiones de GNOME | Activar y configurar extensiones | `sudo dnf install gnome-extensions-app` |
| [ ] | Dash to Dock | Dock (instalada, pero desactivada) | `sudo dnf install gnome-shell-extension-dash-to-dock` |
| [ ] | fastfetch | Información del sistema | `sudo dnf install fastfetch` |
| [ ] | cowsay | Por diversión | `sudo dnf install cowsay` |

Las de los repositorios de Fedora, de una vez:

```bash
sudo dnf install helix gh retroarch gnome-extensions-app fastfetch cowsay
```

## Desarrollo en Rust

- [ ] rustup (cadena `stable`): `curl --proto '=https' --tlsv1.2 -sSf https://sh.rustup.rs | sh`
- [ ] Contenedor `rust-dev`, donde Helix busca `rust-analyzer`: `toolbox create rust-dev`
      (después hay que instalar `rust-analyzer` dentro)
- [ ] `~/.config/helix/languages.toml`:

```toml
[[language]]
name = "rust"

[language-server.rust-analyzer]
command = "toolbox"
args = ["run", "-c", "rust-dev","rust-analyzer"]
```

- [ ] En `~/.bashrc`: `stty -ixon` (libera Ctrl+S y Ctrl+Q en la terminal)

## Las trae Fedora y las uso o están en mi dock

Firefox, Archivos, Editor de texto, Calendario, Calculadora, Software, Boxes, Ptyxis, LibreOffice.

## Las probé y las quité

Ulauncher, Rofi, COSMIC Launcher, GNOME Tweaks, Extension Manager, Amberol (música),
Riff (Spotify), Nostalgia (fondos de GNOME).

DMS y niri (con Go, matugen y xwayland-satellite) seguían instalados ese día, pero no los quiero
de vuelta. Si cambio de idea: `instalar-dms.sh`.

## Copiar antes de formatear

- [ ] `~/Pictures/backgrounds` y `~/Projects`
- [ ] Perfil de Firefox (`~/.config/mozilla`), o tener activa la sincronización
- [ ] Partidas de RetroArch (`~/.config/retroarch/saves` y `states`) y de Steam sin nube
