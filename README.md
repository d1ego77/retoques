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
| Super+Q | Cerrar ventana |
| Ctrl+Alt+L | Bloquear pantalla |
| Super+Shift+H / L | Ir al escritorio izquierdo / derecho |
| Ctrl+Super+H / L | Mover la ventana al escritorio izquierdo / derecho |
| Super+Tab | Cambiar entre ventanas sueltas (Alt+Tab sigue agrupando por app) |
| Super+V | Notificaciones |
| Super+T | Nueva ventana de terminal |

**Extensiones** (paquetes de Fedora, se instalan con `dnf` si faltan)
- Dash to Dock
- AppIndicator
- Caffeine

**Logo del fondo**: las opciones `--logo*` copian los SVG de `fedora-thinkpad-original/` o
`fedora-thinkpad-logos/` a `/usr/share/fedora-logos/` y los muestran con la extensión
Background Logo, con una versión para el tema claro y otra para el oscuro.

## Más detalles

[`retoques-notas.md`](retoques-notas.md) tiene la tabla de atajos completa (con lo que hacía
cada tecla antes), las decisiones tomadas y por qué, y cómo añadir atajos o extensiones nuevas.

## Archivos

| Archivo | Qué es |
|---|---|
| `retoques.sh` | El script |
| `retoques-notas.md` | Notas, decisiones y cómo ampliarlo |
| `fedora-thinkpad-original/` | Logos ThinkPad originales (para `--logo`) |
| `fedora-thinkpad-logos/` | Logos ThinkPad azules (para `--logo_blue`) |

Los logos llevan la marca ThinkPad, que pertenece a Lenovo; por eso el repositorio es privado.
