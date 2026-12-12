# Notas de retoques.sh

Script para dejar GNOME (Fedora) a mi gusto. Probado en GNOME Shell 51.1, Fedora, Wayland.

```bash
./retoques.sh            # aplica todo
./retoques.sh --reset    # deja teclado, atajos, logo y extensiones activas como de fábrica
./retoques.sh --reset full  # igual, y además desinstala las extensiones (también --reset-full)
./retoques.sh --comprobar  # no cambia nada: revisa claves, paquetes y extensiones
./retoques.sh --logo         # logo ThinkPad original en el fondo de escritorio
./retoques.sh --logo_blue    # logo ThinkPad azul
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
Dash to Dock ya no se instala (11-dic-2026), pero si está instalado el script le sigue quitando
Super+Q (`shortcut` vacío); Super+1..9 siguen abriendo las apps del dock.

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
- Blur my Shell — `gnome-shell-extension-blur-my-shell` — `blur-my-shell@aunetx` (con su configuración de fábrica)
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

### Logo del fondo (`--logo`, `--logo_blue`, `--logo_fedora`; aparte: no se aplican con la ejecución normal)

| Opción | Logo | Carpeta (junto al script) | Se copia como |
|---|---|---|---|
| `--logo` | ThinkPad original | `fedora-thinkpad-original/` | `thinkpad_*.svg` |
| `--logo_blue` | ThinkPad azul | `fedora-thinkpad-logos/` | `thinkpad_blue_*.svg` |
| `--logo_fedora` | El de Fedora de fábrica (resetea las claves; no pide sudo) | — | — |

(También valen con guion: `--logo-blue`, `--logo-fedora`.)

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
- Posición, tamaño y opacidad no se cambian (`logo-position`, `logo-size`, `logo-opacity`).
- `--reset` también vuelve al logo de Fedora. Los SVG copiados se quedan en `/usr/share/fedora-logos`.
- No cambia el logo de la pantalla de inicio de sesión (GDM: `org.gnome.login-screen logo`).
- Historia: la primera versión de `--logo` (10-dic-2026) ponía el azul como `thinkpad_*.svg`;
  al ejecutar el `--logo` nuevo esos archivos se sobrescriben con el original.

## Decisiones tomadas
- **Super+Escape no se usa**: GNOME lo usa para recuperar los atajos cuando una app los bloquea (VM, escritorio remoto).
- **Bloquear pantalla en Ctrl+Alt+L** y no en Super+Shift+L, porque Super+Shift+L cambia de escritorio.
- **No instalar Forge ni Pop Shell** (mosaico automático): usan Super+H/J/K/L y chocarían.
- **Blur my Shell**: al principio se decidió no añadirlo; se añadió el 11-dic-2026.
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
