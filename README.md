# retoques

Script para dejar GNOME en Fedora a mi gusto: atajos de teclado estilo vim (Super+H/J/K/L)
y Bloq Mayús como Ctrl. No instala extensiones.

Probado en Fedora con GNOME Shell 51.1 (Wayland).

## Uso

```bash
git clone https://github.com/d1ego77/retoques.git
cd retoques
./retoques.sh                # aplica todo
./retoques.sh --comprobar    # no cambia nada: revisa claves y paquetes
./retoques.sh --reset        # vuelve a dejar teclado y atajos como de fábrica
```

**Sin `sudo`**: si se ejecuta como root, `gsettings` cambiaría la configuración de root y no
la tuya. El script pide la contraseña solo cuando tiene que instalar `xdg-terminal-exec`,
así que hay que lanzarlo desde una terminal donde se pueda escribir la contraseña.

Se puede ejecutar varias veces sin que duplique nada. Si algo falla (por ejemplo, una clave que
cambió de nombre en otra versión de GNOME), sigue con el resto y al final muestra un resumen
con los problemas.

## Qué cambia

**Teclado**
- Bloq Mayús funciona como Ctrl.

**Atajos principales**

| Tecla | Acción |
|---|---|
| Super+H / Super+L | Ventana a la mitad izquierda / derecha |
| Super+K / Super+J | Maximizar / restaurar |
| Super+M | Minimizar |
| Super+Shift+M | Minimizar todas las ventanas |
| Super+Shift+Q | Cerrar ventana |
| Ctrl+Alt+L | Bloquear pantalla |
| Ctrl+Super+H / L | Ir al escritorio izquierdo / derecho |
| Super+Shift+H / L | Mover la ventana al escritorio izquierdo / derecho |
| Super+Tab | Cambiar entre ventanas sueltas (Alt+Tab sigue agrupando por app) |
| Super+O / Super+V | Calendario y notificaciones de la barra |
| Super+T | Nueva ventana de terminal |
| Super+E | Nueva ventana de Archivos (Nautilus) |
| Super+, | Abrir Configuración |
| Super+F | Maximizar / restaurar ventana |
| Super+1..9 | Ir al escritorio 1..9 (si existe) |
| Super+Shift+1..9 | Mover la ventana al escritorio 1..9 (si existe) |
| Super+B | Abrir el navegador |
| Super+N | Nueva ventana del Editor de texto |
| Super+Espacio | Mostrar / ocultar Ulauncher |

Super+Espacio ya no cambia la distribución del teclado: ahora abre Ulauncher (se instala si falta).

**Alacritty** (solo si está instalado)
- Barra de título oscura (`decorations_theme_variant = "Dark"` en `alacritty.toml`).

**Fondos de versiones anteriores** (`fondos.sh`, script aparte)

```bash
./fondos.sh               # instala el fondo oficial de cada versión anterior de Fedora (~520 MB)
./fondos.sh full          # además los extras de cada versión (~1 GB más)
./fondos.sh --quitar      # desinstala los oficiales; los extras no se tocan
./fondos.sh --quitar full # desinstala oficiales y extras
./fondos.sh --lista       # muestra cuáles hay y cuáles están instalados
```

**Fondos de KDE Plasma en GNOME** (`fondos-kde.sh`, script aparte)

```bash
./fondos-kde.sh               # instala los fondos de Plasma 6 (~295 MB) y los muestra en GNOME
./fondos-kde.sh full          # además los clásicos de KDE 4 (~82 MB más)
./fondos-kde.sh --quitar      # desinstala los de Plasma; los clásicos no se tocan
./fondos-kde.sh --quitar full # desinstala los de Plasma y los clásicos
./fondos-kde.sh --lista       # muestra qué hay instalado y cuántos fondos ve GNOME
```

Enlaza cada fondo en `/usr/share/backgrounds/kde/` (junto a los de GNOME, con versión oscura si
la tiene) y los registra en `/usr/share/gnome-background-properties/`, así salen en
Configuración → Apariencia → Fondo con "(KDE)" en el nombre. Tras actualizar los paquetes
conviene volver a ejecutarlo.

**Fondos de MATE en GNOME** (`fondos-mate.sh`, script aparte)

```bash
./fondos-mate.sh           # instala los fondos de MATE (~47 MB) y los muestra en GNOME
./fondos-mate.sh --quitar  # los desinstala
./fondos-mate.sh --lista   # muestra si están instalados y cuántos fondos ve GNOME
```

**Snapshots del sistema** (`snapshots.sh`, script aparte; solo si `/` es btrfs, como en Fedora por defecto)

```bash
./snapshots.sh              # instala snapper + Btrfs Assistant y hace un snapshot antes y después de cada dnf
./snapshots.sh --comprobar  # no cambia nada: dice qué está listo y qué falta
./snapshots.sh --quitar     # deja de hacer snapshots con dnf (no borra los que hay ni desinstala nada)
```

- Instala `snapper`, `btrfs-assistant` y `libdnf5-plugin-actions`, y crea la config `root` de snapper.
- Cada `dnf install`, `update` o `remove` hace un snapshot de `/` antes y otro después
  (acción en `/etc/dnf/libdnf5-plugins/actions.d/snapper.actions`), con el comando como descripción
  (p. ej. `dnf install vlc`).
- Activa `snapper-cleanup.timer`, que borra los más viejos al pasar el límite (`NUMBER_LIMIT`).
- Ver la lista: `sudo snapper -c root list`. Restaurar: Btrfs Assistant → Snapper → Restore.
- `/home` no tiene snapshots.

## Solo los atajos (`gnome-shortcuts-restore.sh`)

Restaura únicamente los atajos de teclado y Bloq Mayús como Ctrl. No instala nada, no pide `sudo`
y no depende de `dnf`, así que sirve también fuera de Fedora (usado en CachyOS con GNOME Shell 51.2).

```bash
./gnome-shortcuts-restore.sh              # aplica los atajos
./gnome-shortcuts-restore.sh --comprobar  # no cambia nada: dice qué falta o es distinto
./gnome-shortcuts-restore.sh --reset      # devuelve estos atajos a los de fábrica
```

Super+T abre Ptyxis (o la terminal de GNOME que haya) y no configura Super+Espacio (Ulauncher).

## Restaurar GNOME tras reinstalar (`restaurar-gnome.sh`)

Un solo archivo, sin depender de los demás: instala lo que falte (Alacritty, tmux, wl-clipboard,
extensiones) y aplica mis atajos actuales, la configuración de Alacritty y tmux y las preferencias
de GNOME. Incluye también lo de `snapshots.sh`.

```bash
./restaurar-gnome.sh snapshots    # primero: snapshots con cada dnf
./restaurar-gnome.sh              # aplica todo
./restaurar-gnome.sh --limpio     # igual, pero antes devuelve GNOME a fábrica
./restaurar-gnome.sh --comprobar  # no cambia nada: dice qué falta o es distinto
./restaurar-gnome.sh --reset      # atajos y Bloq Mayús como de fábrica
```

**Sin `sudo`.** Antes de cambiar nada guarda una copia en `~/restaurar-gnome-copias/`.
A diferencia de `retoques.sh`, Super+T abre Alacritty y no configura Ulauncher.

## Más detalles

[`retoques-notas.md`](retoques-notas.md) tiene la tabla de atajos completa (con lo que hacía
cada tecla antes), las decisiones tomadas y por qué, y cómo añadir atajos nuevos.

## Archivos

| Archivo | Qué es |
|---|---|
| `retoques.sh` | El script |
| `restaurar-gnome.sh` | Todo en uno para después de reinstalar: atajos, Alacritty, tmux, preferencias y snapshots |
| `gnome-shortcuts-restore.sh` | Solo los atajos de GNOME, sin instalar nada; sirve en cualquier distribución |
| `fondos.sh` | Instala o quita los fondos oficiales (y con `full`, los extras) de versiones anteriores de Fedora |
| `fondos-kde.sh` | Instala los fondos de KDE Plasma (y con `full`, los de KDE 4) y los hace visibles en GNOME |
| `fondos-mate.sh` | Instala los fondos de MATE y los hace visibles en GNOME |
| `snapshots.sh` | Snapshot de `/` con snapper antes y después de cada `dnf` (y Btrfs Assistant para restaurar) |
| [`aplicaciones.md`](aplicaciones.md) | Lista de mis aplicaciones, para recordar qué reinstalar |
| `retoques-notas.md` | Notas, decisiones y cómo ampliarlo |
| `fedora-thinkpad-original/` | Logos ThinkPad originales (`retoques.sh` ya no los usa) |
| `fedora-thinkpad-logos/` | Logos ThinkPad azules (`retoques.sh` ya no los usa) |

Los logos llevan la marca ThinkPad, que pertenece a Lenovo.

## Escritorio DMS + niri en Fedora Sway Spin (`instalar-dms.sh`, script aparte)

Instala, sobre una Fedora Sway Spin recién instalada (se usa el spin porque trae
la wifi lista; en Fedora Everything no se logró instalar), el escritorio
[DMS](https://duxlabs.dev) con el compositor niri, la pantalla de login
(greetd + dms-greeter) y todo lo necesario para usarlo a diario: portal para compartir pantalla,
llavero, Nautilus, fuentes, perfiles de energía, códecs (RPM Fusion), Flatpak/Flathub, GNOME Software, mis
aplicaciones y flatpaks. Añade el atajo Super+B para Firefox.

Quita todo lo propio de Sway (sway, waybar, dunst, rofi, foot, kanshi, Thunar,
blueman, sddm...), porque DMS hace de barra, lanzador, notificaciones, polkit,
wifi y bluetooth. Conserva lo que sirve: NetworkManager, wifi, VPN, pavucontrol,
impresoras, etc. (los marca como instalados por el usuario para que dnf no los
borre como dependencias). sddm se quita junto con Sway. Antes de quitar nada comprueba
que niri, dms, dux-greeter y greetd estén listos; si falta algo, no borra nada.
Se puede ejecutar varias veces sin problema.

Se ejecuta desde una consola de texto, no dentro de Sway: pulsar **Ctrl+Alt+F3**,
iniciar sesión y lanzarlo ahí. Si detecta una sesión gráfica, se detiene y lo recuerda.

```bash
./instalar-dms.sh    # como usuario normal, NO con sudo; pide la contraseña una vez
```

Guarda el log en `~/dms-setup/instalar-dms.log` y termina con `dms doctor`. Al acabar, reiniciar.

En una VM de GNOME Boxes instala también `spice-vdagent` (resolución automática) y pone escala 2.
Ahí niri necesita aceleración 3D: con renderizado por software deja la pantalla en negro.
