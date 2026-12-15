# Notas de retoques.sh

Script para dejar GNOME (Fedora) a mi gusto. Probado en GNOME Shell 51.1, Fedora, Wayland.

```bash
./retoques.sh            # aplica todo
./retoques.sh --reset    # deja teclado, atajos, logo y extensiones activas como de fábrica
./retoques.sh --reset full  # igual, y además desinstala las extensiones (también --reset-full)
./retoques.sh --comprobar  # no cambia nada: revisa claves, paquetes y extensiones
./retoques.sh --logo         # logo ThinkPad original en el fondo de escritorio
./retoques.sh --logo_blue    # logo ThinkPad azul
./retoques.sh --logo_white   # logo ThinkPad blanco con tema claro y oscuro
./retoques.sh --logo_fedora  # vuelve al logo de Fedora
```

**Nunca con `sudo`** (`sudo ./retoques.sh ...`): gsettings guardaría los cambios en la
configuración de root y no en la mía (pasó el 10-dic-2026 con `--logo`: copiaba los SVG pero
el fondo no cambiaba). Desde entonces el script se niega a ejecutarse como root. Él mismo pide
sudo solo para instalar paquetes o copiar los logos.

**Al instalar una versión nueva de GNOME/Fedora:** primero `./retoques.sh --comprobar`.
Dice si alguna clave ya no existe, si algún paquete no está en los repositorios, si alguna
extensión instalada no es compatible (OUT OF DATE / ERROR) o si Ptyxis perdió `new-window`.

Al aplicar, el script no se detiene por un error: si falla un `gsettings set` (clave renombrada)
o un paquete, sigue con lo demás y al final muestra un resumen "Terminado con N problema(s)"
(código de salida 1). Si `dnf` falla con todos juntos, reintenta paquete por paquete.

Se puede ejecutar varias veces sin problema: cada línea fija el valor completo y no duplica nada.
Si cambio un atajo a mano en Configuración, el script lo pisa al volver a ejecutarlo:
los cambios conviene hacerlos en el script.

## Qué hace

### Teclado
- Bloq Mayús funciona como Ctrl (`ctrl:nocaps`). Se añade sin borrar otras opciones xkb.

### Atajos

| Tecla | Acción | Antes (fábrica) |
|---|---|---|
| Super+H / Super+L | Ventana a mitad izquierda / derecha | Super+← / Super+→ |
| Super+K | Maximizar | Super+↑ |
| Super+J | Restaurar tamaño (Alt+F5 se mantiene) | Super+↓ |
| Super+M | Minimizar | Super+H |
| Super+Shift+M | Minimizar todas las ventanas (`show-desktop`; repetirlo las vuelve a mostrar) | — |
| Ctrl+Alt+L | Bloquear pantalla | Super+L |
| Super+Shift+H / L | Ir al escritorio izquierdo / derecho (igual que Super+Alt+←/→) | — |
| Super+Shift+K / J | Igual que Super+Alt+↑/↓ (desplaza la vista de Actividades) | — |
| Ctrl+Super+H / L | Mover la ventana al escritorio izquierdo / derecho | — |
| Super+V | Notificaciones (se quitó Super+M de esta acción) | Super+V y Super+M |
| Super+Q | Cerrar ventana (Alt+F4 se mantiene) | Alt+F4 (Super+Q lo usaba Dash to Dock) |
| Super+Tab / Shift+Super+Tab | Cambiar entre ventanas sueltas del escritorio actual (sin agrupar por app) | Selector de apps agrupadas |
| Alt+Tab / Shift+Alt+Tab | Cambiar entre aplicaciones (agrupadas, como de fábrica) | Igual |
| Super+T | Abrir una ventana nueva de la terminal por defecto (`xdg-terminal-exec`, ahora Ptyxis) | — |

Super+flechas ya NO hacen nada (se cambiaron por hjkl, a propósito).
El script instala Dash to Dock y le quita Super+Q (`shortcut` vacío); Super+1..9 siguen abriendo
las apps del dock.

Super+T es un atajo personalizado (`custom-keybindings/retoques-terminal/`): sale en
Configuración → Teclado → Atajos personalizados. `--reset` quita solo ese, no otros que haya.
Abre lo que diga `xdg-terminal-exec` (se instala si falta). Para cambiar de terminal:
`~/.config/xdg-terminals.list` con el `.desktop` preferido.
El script crea ese archivo (solo si no existe) con `org.gnome.Ptyxis.desktop:new-window`:
el `:new-window` hace falta porque Ptyxis, lanzado sin argumentos, solo trae al frente la
ventana que ya está abierta. `--reset` lo borra si sigue con ese contenido exacto.
Comprobar qué se ejecutará: `xdg-terminal-exec --print-cmd`.

Super+Alt+flechas y Super+Shift+flechas (mover a otro monitor) siguen funcionando.

### Extensiones (solo de los repositorios oficiales de Fedora)
- AppIndicator — `gnome-shell-extension-appindicator` — `appindicatorsupport@rgcjonas.gmail.com`
- Instala también la app Extensiones (`gnome-extensions-app`) si falta.
- Pide contraseña de sudo solo si falta algún paquete.
- Las extensiones recién instaladas pueden necesitar cerrar sesión y volver a entrar (Wayland).
- `--reset` las desactiva, pero NO las desinstala. `--reset full` (o `--reset-full`) además las
  desinstala: con `sudo dnf remove`.
  También quita la app Extensiones (`gnome-extensions-app`) y `xdg-terminal-exec`: no vienen de
  serie, los instala el script. No quita Background Logo (viene de serie en Fedora Workstation) ni
  los SVG del logo. El comando `gnome-extensions` es parte de `gnome-shell` y no se puede quitar. Hay que cerrar sesión para que desaparezcan.
- Si una extensión se desactivó a mano en la app Extensiones (está en `disabled-extensions`),
  el script lo respeta y solo lo avisa. Para reactivarla: app Extensiones.

### Logo del fondo (`--logo`, `--logo_blue`, `--logo_white`, `--logo_fedora`; aparte: no se aplican con la ejecución normal)

| Opción | Logo | Carpeta (junto al script) | Se copia como |
|---|---|---|---|
| `--logo` | ThinkPad original | `fedora-thinkpad-original/` | `thinkpad_*.svg` |
| `--logo_blue` | ThinkPad azul | `fedora-thinkpad-logos/` | `thinkpad_blue_*.svg` |
| `--logo_white` | ThinkPad blanco (el de `--logo` para tema oscuro) con los dos temas | `fedora-thinkpad-original/` | `thinkpad_*.svg` |
| `--logo_fedora` | El de Fedora de fábrica (resetea las claves; no pide sudo) | — | — |

(También valen con guion: `--logo-blue`, `--logo-white`, `--logo-fedora`.)

- Las carpetas tienen los SVG con los mismos nombres que los de Fedora (`fedora_*.svg`).
- Se copian a `/usr/share/fedora-logos/` (donde están los originales del paquete `fedora-logos`)
  con otro prefijo: los `fedora_*.svg` originales no se tocan (una actualización los pisaría).
  Pide sudo solo si los archivos no están o han cambiado.
  Hay que ejecutarlo desde una terminal: con `!` dentro de Claude Code, sudo no puede pedir la
  contraseña. Si la copia falla, el script no cambia el logo (si no, el fondo se quedaría sin logo).
- Los muestra la extensión Background Logo de Fedora (`gnome-shell-extension-background-logo`,
  `background-logo@fedorahosted.org`), que viene de serie en Fedora Workstation; si falta, se instala.
- Cada tema con su versión: `logo-file` (tema claro) → `*lightbackground.svg` (letras oscuras),
  `logo-file-dark` (tema oscuro) → `*darkbackground.svg` (letras blancas)
  (`org.gnome.shell.extensions.background-logo`), más `logo-always-visible true`
  (se ve en el fondo de todos los escritorios, no solo en Actividades).
- `--logo_white` (12-dic-2026): igual que `--logo`, pero `logo-file` (tema claro) también apunta a
  `thinkpad_darkbackground.svg` (letras blancas), así que se ve blanco tenga el sistema tema claro u oscuro.
  Es una opción aparte: `--logo` y `--logo_blue` siguen con claro/oscuro.
- Posición, tamaño y opacidad no se cambian (`logo-position`, `logo-size`, `logo-opacity`).
- `--reset` también vuelve al logo de Fedora. Los SVG copiados se quedan en `/usr/share/fedora-logos`.
- No cambia el logo de la pantalla de inicio de sesión (GDM: `org.gnome.login-screen logo`).
- Historia: la primera versión de `--logo` (10-dic-2026) ponía el azul como `thinkpad_*.svg`;
  al ejecutar el `--logo` nuevo esos archivos se sobrescriben con el original.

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
  en `post_transaction` crea el `post` enlazado. Descripción = PID de dnf (sale en `/var/log/dnf5.log`).
  Pasa con cualquier transacción: install, update/upgrade y también remove.
- Activa `snapper-cleanup.timer` (cada hora borra los que pasan de `NUMBER_LIMIT`, cleanup `number`).
- Se puede ejecutar varias veces: solo cambia lo que falta. Al instalar Fedora de cero, ejecutarlo
  antes que `retoques.sh` para que lo que instale retoques ya quede con snapshot.
- Restaurar: Btrfs Assistant → Snapper → Restore (y reiniciar), o
  `sudo snapper -c root undochange PRE..POST`. Si no arranca: kernel anterior en GRUB o USB live
  (`/boot` es ext4 aparte y no entra en los snapshots).

## Decisiones tomadas
- **Super+Escape no se usa**: GNOME lo usa para recuperar los atajos cuando una app los bloquea (VM, escritorio remoto).
- **Bloquear pantalla en Ctrl+Alt+L** y no en Super+Shift+L, porque Super+Shift+L cambia de escritorio.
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
4. Para una extensión: añadir `"paquete uuid"` a la lista `EXTENSIONES`.
   Otro paquete cualquiera: añadirlo a `PAQUETES`.
   El uuid se saca con: `dnf repoquery -l PAQUETE | grep -o 'extensions/[^/]*' | sort -u`
5. Comprobar la sintaxis: `bash -n retoques.sh`
