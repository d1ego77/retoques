# retoques

Script para dejar GNOME en Fedora a mi gusto: atajos de teclado estilo vim (Super+H/J/K/L),
Bloq Mayús como Ctrl, extensiones de los repositorios oficiales de Fedora y logo ThinkPad
en el fondo de escritorio.

Probado en Fedora con GNOME Shell 51.1 (Wayland).

## Uso

```bash
git clone https://github.com/d1ego77/retoques.git
cd retoques
./retoques.sh                # aplica todo
./retoques.sh --comprobar    # no cambia nada: revisa claves, paquetes y extensiones
./retoques.sh --reset        # vuelve a dejar teclado, atajos, logo y extensiones como de fábrica
./retoques.sh --logo         # logo ThinkPad original en el fondo
./retoques.sh --logo_blue    # logo ThinkPad azul
./retoques.sh --logo_white   # logo ThinkPad blanco, con tema claro y oscuro
./retoques.sh --logo_fedora  # vuelve al logo de Fedora
```

**Sin `sudo`**: si se ejecuta como root, `gsettings` cambiaría la configuración de root y no
la tuya. El script pide la contraseña solo cuando tiene que instalar paquetes o copiar logos,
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
| Super+Q | Cerrar ventana |
| Ctrl+Alt+L | Bloquear pantalla |
| Super+Shift+H / L | Ir al escritorio izquierdo / derecho |
| Ctrl+Super+H / L | Mover la ventana al escritorio izquierdo / derecho |
| Super+Tab | Cambiar entre ventanas sueltas (Alt+Tab sigue agrupando por app) |
| Super+V | Notificaciones |
| Super+T | Nueva ventana de terminal |

**Extensiones** (paquetes de Fedora, se instalan con `dnf` si faltan)
- AppIndicator
- Dash to Dock, configurado parecido al dock de Ubuntu (izquierda, altura completa, puntos, papelera)

**Logo del fondo**: las opciones `--logo*` copian los SVG de `fedora-thinkpad-original/` o
`fedora-thinkpad-logos/` a `/usr/share/fedora-logos/` y los muestran con la extensión
Background Logo, con una versión para el tema claro y otra para el oscuro
(`--logo_white` usa la blanca con los dos temas).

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
  (acción en `/etc/dnf/libdnf5-plugins/actions.d/snapper.actions`).
- Activa `snapper-cleanup.timer`, que borra los más viejos al pasar el límite (`NUMBER_LIMIT`).
- Ver la lista: `sudo snapper -c root list`. Restaurar: Btrfs Assistant → Snapper → Restore.
- `/home` no tiene snapshots.

## Más detalles

[`retoques-notas.md`](retoques-notas.md) tiene la tabla de atajos completa (con lo que hacía
cada tecla antes), las decisiones tomadas y por qué, y cómo añadir atajos o extensiones nuevas.

## Archivos

| Archivo | Qué es |
|---|---|
| `retoques.sh` | El script |
| `fondos.sh` | Instala o quita los fondos oficiales (y con `full`, los extras) de versiones anteriores de Fedora |
| `fondos-kde.sh` | Instala los fondos de KDE Plasma (y con `full`, los de KDE 4) y los hace visibles en GNOME |
| `fondos-mate.sh` | Instala los fondos de MATE y los hace visibles en GNOME |
| `snapshots.sh` | Snapshot de `/` con snapper antes y después de cada `dnf` (y Btrfs Assistant para restaurar) |
| `retoques-notas.md` | Notas, decisiones y cómo ampliarlo |
| `fedora-thinkpad-original/` | Logos ThinkPad originales (para `--logo`) |
| `fedora-thinkpad-logos/` | Logos ThinkPad azules (para `--logo_blue`) |

Los logos llevan la marca ThinkPad, que pertenece a Lenovo.
