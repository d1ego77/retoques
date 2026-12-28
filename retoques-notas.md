# Notas de retoques.sh

Script para dejar GNOME (Fedora) a mi gusto. Probado en GNOME Shell 51.1, Fedora, Wayland.

```bash
./retoques.sh            # aplica todo
./retoques.sh --reset    # deja teclado y atajos como de fábrica
./retoques.sh --reset full  # igual, y además desinstala xdg-terminal-exec y ulauncher (también --reset-full)
./retoques.sh --comprobar  # no cambia nada: revisa claves y paquetes
```

**Nunca con `sudo`** (`sudo ./retoques.sh ...`): gsettings guardaría los cambios en la
configuración de root y no en la mía (pasó el 10-dic-2026 con `--logo`: copiaba los SVG pero
el fondo no cambiaba). Desde entonces el script se niega a ejecutarse como root. Él mismo pide
sudo solo para instalar `xdg-terminal-exec`.

**Al instalar una versión nueva de GNOME/Fedora:** primero `./retoques.sh --comprobar`.
Dice si alguna clave ya no existe, si algún paquete no está en los repositorios
o si Ptyxis perdió `new-window`.

Al aplicar, el script no se detiene por un error: si falla un `gsettings set` (clave renombrada)
o un paquete, sigue con lo demás y al final muestra un resumen "Terminado con N problema(s)"
(código de salida 1). Si `dnf` falla con todos juntos, reintenta paquete por paquete.

Se puede ejecutar varias veces sin problema: cada línea fija el valor completo y no duplica nada.
Si cambio un atajo a mano en Configuración, el script lo pisa al volver a ejecutarlo:
los cambios conviene hacerlos en el script.

## Qué hace

### Teclado
- Bloq Mayús funciona como Ctrl (`ctrl:nocaps`). Se añade sin borrar otras opciones xkb.

### Alacritty
- Barra de título oscura: `decorations_theme_variant = "Dark"` en la sección `[window]` de
  `~/.config/alacritty/alacritty.toml`. Solo si Alacritty está instalado (el script no lo instala);
  no toca el resto del archivo. `--reset` quita esa línea.

### Atajos

| Tecla | Acción | Antes (fábrica) |
|---|---|---|
| Super+H / Super+L | Ventana a mitad izquierda / derecha | Super+← / Super+→ |
| Super+K | Maximizar | Super+↑ |
| Super+J | Restaurar tamaño (Alt+F5 se mantiene) | Super+↓ |
| Super+M | Minimizar | Super+H |
| Super+Shift+M | Minimizar todas las ventanas (`show-desktop`; repetirlo las vuelve a mostrar) | — |
| Ctrl+Alt+L | Bloquear pantalla | Super+L |
| Ctrl+Super+H / L | Ir al escritorio izquierdo / derecho (igual que Super+Alt+←/→) | — |
| Super+Shift+K / J | Igual que Super+Alt+↑/↓ (desplaza la vista de Actividades) | — |
| Super+Shift+H / L | Mover la ventana al escritorio izquierdo / derecho | — |
| Super+V | Notificaciones (se quitó Super+M de esta acción) | Super+V y Super+M |
| Super+O | Calendario de la barra (`toggle-message-tray`, el mismo panel que Super+V) | Bloquear la rotación de pantalla (`rotate-video-lock-static`, se deja solo la tecla física) |
| Super+Shift+Q | Cerrar ventana (Alt+F4 se mantiene) | Alt+F4 (Super+Q lo usaba Dash to Dock) |
| Super+Tab / Shift+Super+Tab | Cambiar entre ventanas sueltas del escritorio actual (sin agrupar por app) | Selector de apps agrupadas |
| Alt+Tab / Shift+Alt+Tab | Cambiar entre aplicaciones (agrupadas, como de fábrica) | Igual |
| Super+T | Abrir una ventana nueva de la terminal por defecto (`xdg-terminal-exec`, ahora Ptyxis) | — |
| Super+, | Abrir Configuración de GNOME (`control-center`) | — |
| Super+F | Maximizar o restaurar la ventana (`toggle-maximized`; Alt+F10 se mantiene) | — |
| Super+E | Abrir una ventana nueva de Archivos en la carpeta personal (`nautilus --new-window`) | — |
| Super+1..9 | Ir al escritorio 1..9 (`switch-to-workspace-N`; si no existe, no hace nada; Super+Inicio se mantiene) | Abrir la app N del dash (`switch-to-application-N`, se vacía) |
| Super+Shift+1..9 | Mover la ventana al escritorio 1..9 (`move-to-workspace-N`; Super+Shift+Inicio se mantiene) | — |
| Super+B | Abrir el navegador por defecto (`media-keys www`) | — |
| Super+N | Abrir una ventana nueva del Editor de texto (`gnome-text-editor --new-window`) | Enfocar la notificación activa (`focus-active-notification`, se vacía) |
| Super+Espacio | Mostrar / ocultar Ulauncher (`ulauncher-toggle`) | Cambiar la distribución del teclado (`switch-input-source`, se vacía) |
| Super+Shift+Espacio | Nada (`switch-input-source-backward` vacío) | Cambiar la distribución del teclado (hacia atrás) |

Super+flechas ya NO hacen nada (se cambiaron por hjkl, a propósito).
El script ya no configura Dash to Dock: si se activa, por defecto usa Super+Q, que ya no choca con
cerrar ventana (ahora es Super+Shift+Q).

Super+T es un atajo personalizado (`custom-keybindings/retoques-terminal/`): sale en
Configuración → Teclado → Atajos personalizados. `--reset` quita solo ese, no otros que haya.
Abre lo que diga `xdg-terminal-exec` (se instala si falta). Para cambiar de terminal:
`~/.config/xdg-terminals.list` con el `.desktop` preferido.
El script crea ese archivo (solo si no existe) con `org.gnome.Ptyxis.desktop:new-window`:
el `:new-window` hace falta porque Ptyxis, lanzado sin argumentos, solo trae al frente la
ventana que ya está abierta. `--reset` lo borra si sigue con ese contenido exacto.
Comprobar qué se ejecutará: `xdg-terminal-exec --print-cmd`.

Super+E también es un atajo personalizado (`custom-keybindings/retoques-nautilus/`) que ejecuta
`nautilus --new-window`, para que cada pulsación abra una ventana distinta. No se usa la acción
de GNOME "Abrir la carpeta personal" (`media-keys home`) porque reutiliza la ventana ya abierta.
`--reset` lo quita igual que el de Super+T.

Super+N es otro atajo personalizado (`custom-keybindings/retoques-editor/`) con
`gnome-text-editor --new-window`. Sustituye al que se había hecho a mano (`custom0`), que se borró
para no tener dos atajos con la misma tecla.

Super+Espacio es otro atajo personalizado (`custom-keybindings/ulauncher-toggle/`) que ejecuta
`ulauncher-toggle`. El script instala `ulauncher` (está en los repos de Fedora) si falta;
`--reset full` lo desinstala junto con xdg-terminal-exec. La clave de IBus
`org.freedesktop.ibus.general.hotkey triggers` también vale `<Super>space`, pero en GNOME no se usa:
si alguna vez Super+Espacio cambia la distribución en vez de abrir Ulauncher, vaciarla.

Super+Alt+flechas y Super+Shift+flechas (mover a otro monitor) siguen funcionando.

## fondos.sh: fondos oficiales de versiones anteriores (12-dic-2026)

Script aparte (no lo llama `retoques.sh`).

```bash
./fondos.sh               # instala los fondos oficiales de todas las versiones anteriores de Fedora
./fondos.sh full          # oficiales + extras (también --full)
./fondos.sh --quitar      # desinstala solo los oficiales; los extras se quedan
./fondos.sh --quitar full # desinstala oficiales y extras (también --quitar-full)
./fondos.sh --lista       # no cambia nada: muestra oficiales y extras, y cuáles están instalados
```

- **Oficial** = el fondo por defecto de cada versión, en su paquete GNOME: `fNN-backgrounds-gnome`
  (F21 a la versión actual − 1) y los de antes de F21 con nombre en clave: goddard (F13),
  laughlin (F14), lovelock (F15), verne (F16), beefy-miracle (F17), spherical-cow (F18),
  schroedinger-cat (F19). heisenbug (F20) ya no está en los repositorios.
- **Extras** = los del concurso de cada versión (`*-backgrounds-extras-gnome`): F21–F40 y
  laughlin, verne, spherical-cow, schroedinger-cat (desde F41 Fedora ya no publica extras).
  Solo se instalan o quitan con `full` (añadido el 12-dic-2026); sin `full` no se tocan. Son independientes:
  quitar `fNN-backgrounds-gnome` no arrastra `fNN-backgrounds-extras-gnome`.
- No toca la versión actual (`f45-backgrounds-gnome`, la lista se calcula con `rpm -E %fedora`),
  ni `gnome-backgrounds`, ni `desktop-backgrounds-gnome`, ni `fedora-jam-backgrounds-gnome`.
- La lista de `fNN` sale de los repositorios: al pasar a Fedora 46, f45 entra solo.
- Instalar los oficiales: ~520 MB (31 paquetes); los extras, ~1 GB más (24 paquetes) (dic-2026). `dnf remove` quita también los `-base`/`-single`
  que entraron como dependencia.
- `--quitar` quita **todos** los oficiales anteriores instalados, también los que se instalaron a
  mano antes del script (f40 y spherical-cow se instalaron así el 11 y 12-dic-2026).
- Si el fondo en uso (`picture-uri` / `picture-uri-dark`) es de un paquete que se va a quitar
  (o de su `-base`/`-single`), primero vuelve al fondo de fábrica.
- Los fondos se eligen en Configuración → Apariencia → Fondo.

## fondos-kde.sh: fondos de KDE Plasma en GNOME (12-dic-2026)

```bash
./fondos-kde.sh               # plasma-workspace-wallpapers (~295 MB, Plasma 6)
./fondos-kde.sh full          # además kde-wallpapers (~82 MB, clásicos de KDE 4)
./fondos-kde.sh --quitar [full]
./fondos-kde.sh --lista
```

- Los dos paquetes solo dependen de `kde-filesystem`: no instalan nada de Plasma.
- Dejan cada fondo en `/usr/share/wallpapers/NOMBRE/contents/images/` (varias resoluciones;
  `images_dark/` si tiene versión oscura), donde GNOME no mira.
- El script enlaza (no copia) la imagen apaisada más grande de cada uno en
  `/usr/share/backgrounds/kde/NOMBRE.png` (y `NOMBRE-dark.png`) y genera
  `/usr/share/gnome-background-properties/kde-plasma.xml` / `kde-clasicos.xml`.
  Nombre = `KPlugin.Name` de `metadata.json` (Plasma) o `Name=` de `metadata.desktop` (KDE 4), con " (KDE)".
- Todo se regenera según lo instalado y solo toca el disco si algo cambió. Si un update de
  `plasma-workspace-wallpapers` cambia nombres de archivo, los enlaces quedan rotos hasta
  volver a ejecutarlo; `--lista` lo avisa.
- `--quitar`: si el fondo en uso es de KDE, vuelve al de fábrica antes de desinstalar.
- No usa `fNN-backgrounds-kde`: son los mismos fondos de Fedora que ya instala `fondos.sh`
  (solo cambia la carpeta para KDE).

## snapshots.sh: snapshot antes y después de cada dnf (12-dic-2026)

```bash
./snapshots.sh              # configura todo (pide sudo solo si falta algo)
./snapshots.sh --comprobar  # no cambia nada
./snapshots.sh --quitar     # quita la acción de dnf y apaga snapper-cleanup.timer
```

- Solo si `/` es btrfs (`findmnt -no FSTYPE /`); si no, avisa y sale.
- Instala `snapper`, `btrfs-assistant` y `libdnf5-plugin-actions`.
- Crea la config `root` (`snapper -c root create-config /`) si no existe.
- Escribe `/etc/dnf/libdnf5-plugins/actions.d/snapper.actions` (texto en `ACCION_TEXTO`):
  en `pre_transaction` crea un snapshot `pre` y guarda su número en `tmp.snapper_pre_number`;
  en `post_transaction` crea el `post` enlazado. Descripción = comando ejecutado, p. ej. `dnf install vlc`
  (`ps -o args= -p ${pid}`; antes era solo el PID de dnf, que no decía nada).
  Pasa con cualquier transacción: install, update/upgrade y también remove.
- Activa `snapper-cleanup.timer` (cada hora borra los que pasan de `NUMBER_LIMIT`, cleanup `number`).
- Se puede ejecutar varias veces: solo cambia lo que falta. Al instalar Fedora de cero, ejecutarlo
  antes que `retoques.sh` para que lo que instale retoques ya quede con snapshot.
- Restaurar: Btrfs Assistant → Snapper → Restore (y reiniciar), o
  `sudo snapper -c root undochange PRE..POST`. Si no arranca: kernel anterior en GRUB o USB live
  (`/boot` es ext4 aparte y no entra en los snapshots).

## restaurar-gnome.sh: todo en uno para reinstalar (22-dic-2026)

- Los datos van dentro del script: `atajos` y `preferencias` (formato `dconf dump`),
  `alacritty_toml`, `alacritty_colores` y `tmux_conf`. Son una foto del 22-dic-2026: si cambio algo
  en el equipo, hay que actualizarlo ahí (`--comprobar` dice qué es distinto).
- `snapshots` es `snapshots.sh` más `TIMELINE_CREATE=no` (sin snapshots cada hora).
- No incluye los fondos ni nada de DMS/niri: no hacen falta tras reinstalar.
- `--limpio` borra `/org/gnome/` de dconf antes de aplicar. Siempre se guarda antes `dconf.ini`.

## Decisiones tomadas
- **Super+Escape no se usa**: GNOME lo usa para recuperar los atajos cuando una app los bloquea (VM, escritorio remoto).
- **Bloquear pantalla en Ctrl+Alt+L** y no en Super+Shift+L, porque Super+Shift+L mueve la ventana de escritorio.
- **No instalar Forge ni Pop Shell** (mosaico automático): usan Super+H/J/K/L y chocarían.
- **Blur my Shell**: al principio se decidió no añadirlo; se añadió el 11-dic-2026 y se quitó el 12-dic-2026.
  El script ya no la instala, ni la activa, ni la desactiva con `--reset`. Si quedó instalada:
  `gnome-extensions disable blur-my-shell@aunetx` y `sudo dnf remove gnome-shell-extension-blur-my-shell`.
- **Terminal transparente quitada** (10-dic-2026): el script ponía Ptyxis con opacidad 0.97
  en el perfil por defecto; se quitó. Ya no la pone, ni la resetea, ni la comprueba.
  Si quedó transparente: Ptyxis → Preferencias → Perfil → Transparencia.
- **Logo siempre blanco** (10-dic-2026): antes el tema claro usaba el de letras negras/azules
  (`*lightbackground.svg`); ahora se usa el blanco con los dos temas. Los `*lightbackground.svg`
  se siguen copiando a `/usr/share/fedora-logos` pero no se usan.
- **Logo claro/oscuro otra vez** (10-dic-2026): se deshizo lo anterior; el tema claro vuelve a
  usar `*lightbackground.svg` y el oscuro `*darkbackground.svg`.
- **Hot Edge probado y descartado** (12-dic-2026): `hotedge@jonathan.jdoda.ca`, de
  extensions.gnome.org (no está en Fedora). El borde inferior no siempre abría Actividades:
  no merecía la excepción a "solo repos de Fedora". Quitado del script y desinstalado.
- **Dash to Dock y Caffeine quitados** (11-dic-2026): el script ya no los instala ni los activa.
  No se desinstalan: si siguen instalados, se quitan con
  `sudo dnf remove gnome-shell-extension-dash-to-dock gnome-shell-extension-caffeine`.
  Alternativas nativas a Caffeine: Configuración → Energía, o
  `gnome-session-inhibit --inhibit idle:suspend sleep infinity`.

- **Dash to Dock de vuelta** (15-dic-2026): se instala otra vez y se configura parecido al de Ubuntu
  (lista `DOCK_AJUSTES` de `retoques.sh`). Diferencias a propósito: se oculta en vez de estar fijo
  y no usa Super+Q. Caffeine sigue fuera del script.

- **Solo teclado** (15-dic-2026): `retoques.sh` ya no instala, activa ni configura extensiones
  (AppIndicator, Dash to Dock, app Extensiones) ni tiene las opciones `--logo*`. Quedan los atajos,
  Bloq Mayús como Ctrl y `xdg-terminal-exec` (para Super+T). No se desinstaló nada del sistema.
  `--reset` ya no toca extensiones ni logo. La versión anterior está en git (d4c3b6b).

- **Snapshots en script aparte** (12-dic-2026): `snapshots.sh` y no dentro de `retoques.sh`
  (no es parte de GNOME). Solo de `/`, no de `/home`. No activa `snapper-timeline.timer`
  (snapshots cada hora) ni `grub-btrfs` (con `/boot` en ext4 aparte no es fiable).
  `--quitar` no borra snapshots ni desinstala paquetes: solo quita la acción de dnf y apaga
  la limpieza.

## Cómo añadir algo más
1. Ver si una tecla ya está ocupada:
   ```bash
   gsettings list-recursively | grep -i "<Super>x'"
   ```
2. Ver el valor actual de un atajo:
   ```bash
   gsettings get org.gnome.desktop.wm.keybindings NOMBRE
   ```
3. Añadir la línea `poner ESQUEMA CLAVE VALOR` en el script (no `gsettings set`, para que
   los fallos salgan en el resumen) y la clave a la lista `CLAVES`
   (para que `--reset` la deshaga y `--comprobar` la revise).
4. Para un paquete: añadirlo a `PAQUETES`.
5. Comprobar la sintaxis: `bash -n retoques.sh`
