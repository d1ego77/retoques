#!/bin/bash
# Fondos de escritorio de MATE, disponibles en GNOME (Configuración → Apariencia → Fondo).
# Uso:
#   ./fondos-mate.sh            instala los fondos de MATE (mate-backgrounds, ~47 MB)
#   ./fondos-mate.sh --quitar   los desinstala
#   ./fondos-mate.sh --lista    no cambia nada: muestra si están instalados y cuántos ve GNOME
# Sin sudo: el script lo pide solo para instalar, desinstalar o copiar.
#
# El paquete deja las imágenes en /usr/share/backgrounds/mate/, pero las anuncia en
# /usr/share/mate-background-properties/, que GNOME no mira. El script genera a partir de esos XML
# los /usr/share/gnome-background-properties/mate-*.xml (sin "Sin fondo" y, si una imagen está en
# varias resoluciones, solo con la mayor). No copia imágenes. Tras actualizar el paquete conviene
# volver a ejecutarlo (--lista avisa si falta alguna imagen).
# Los fNN-backgrounds-mate de Fedora no se usan: son los mismos fondos que ya instala fondos.sh.

if (( EUID == 0 )); then
    echo "No lo ejecutes con sudo: el fondo en uso se cambiaría en la configuración de root."
    echo "Usa: ./fondos-mate.sh ${*}   (pedirá la contraseña solo cuando haga falta)"
    exit 1
fi

PAQUETE=mate-backgrounds
IMAGENES=/usr/share/backgrounds/mate
XML_MATE=/usr/share/mate-background-properties
XML_DIR=/usr/share/gnome-background-properties
GRUPOS=(abstract desktop nature)   # mate-GRUPO.xml

FALLOS=()
fallo() { FALLOS+=("$1"); echo "  ✗ $1"; }
instalado() { rpm -q "$1" >/dev/null 2>&1; }

uso() {
    echo "Uso: ./fondos-mate.sh | --quitar | --lista"
    exit 2
}

ACCION=instalar
for a in "$@"; do
    case "$a" in
        --quitar) ACCION=quitar ;;
        --lista)  ACCION=lista ;;
        *) echo "Opción desconocida: $a"; uso ;;
    esac
done

# convertir ORIGEN DESTINO: XML de MATE -> XML de GNOME
convertir() {
    python3 -I - "$1" "$2" <<'PY'
import os, re, sys
import xml.etree.ElementTree as ET

origen, destino = sys.argv[1:]
mejores = {}   # imagen sin _ANCHOxALTO -> (área, fondo); conserva el orden del original
for w in ET.parse(origen).getroot().iter("wallpaper"):
    ruta = (w.findtext("filename") or "").strip()
    if w.get("deleted") == "true" or not os.path.isfile(ruta):
        continue   # "(none)" = sin fondo
    base = os.path.splitext(ruta)[0]
    m = re.search(r"_(\d+)x(\d+)$", base)
    area = int(m[1]) * int(m[2]) if m else 0
    clave = base[:m.start()] if m else base
    if clave not in mejores or area > mejores[clave][0]:
        mejores[clave] = (area, w, ruta)
if not mejores:
    sys.exit("sin fondos en " + origen)

raiz = ET.Element("wallpapers")
for clave, (_, w, ruta) in mejores.items():
    nuevo = ET.SubElement(raiz, "wallpaper", deleted="false")
    # El primer <name> sin xml:lang es el original; las traducciones no se copian
    nombre = next((n.text for n in w.findall("name") if not n.attrib and n.text), None)
    nombre = re.sub(r"\s*[(\[]?\d+\s*x\s*\d+[)\]]?$", "", (nombre or os.path.basename(clave)).strip())
    ET.SubElement(nuevo, "name").text = nombre if "MATE" in nombre else nombre + " (MATE)"
    ET.SubElement(nuevo, "filename").text = ruta
    for campo, defecto in (("options", "zoom"), ("shade_type", "solid"),
                           ("pcolor", "#000000"), ("scolor", "#000000")):
        ET.SubElement(nuevo, campo).text = (w.findtext(campo) or defecto).strip()
ET.indent(raiz)
with open(destino, "w", encoding="utf-8") as f:
    f.write('<?xml version="1.0" encoding="UTF-8"?>\n'
            '<!DOCTYPE wallpapers SYSTEM "gnome-wp-list.dtd">\n'
            '<!-- Generado por fondos-mate.sh a partir de mate-backgrounds. No editar: se regenera. -->\n')
    f.write(ET.tostring(raiz, encoding="unicode") + "\n")
PY
}

# registrar: deja los XML de GNOME como corresponde a lo instalado (solo toca el disco si cambia algo)
registrar() {
    local tmp g nuevo actual
    tmp=$(mktemp -d)
    for g in "${GRUPOS[@]}"; do
        nuevo=$tmp/mate-$g.xml actual=$XML_DIR/mate-$g.xml
        if instalado "$PAQUETE"; then
            convertir "$XML_MATE/mate-$g.xml" "$nuevo" || { fallo "No se pudo convertir mate-$g.xml"; continue; }
            cmp -s "$nuevo" "$actual" && continue
            sudo install -m 644 "$nuevo" "$actual" || fallo "No se pudo copiar mate-$g.xml a $XML_DIR"
        elif [[ -e $actual ]]; then
            sudo rm -f "$actual" || fallo "No se pudo borrar $actual"
        fi
    done
    rm -rf "$tmp"
}

# contar: cuántos fondos de MATE ve GNOME y cuántas imágenes faltan
contar() {
    local total=0 faltan=0 g ruta
    for g in "${GRUPOS[@]}"; do
        [[ -f $XML_DIR/mate-$g.xml ]] || continue
        while read -r ruta; do
            total=$((total + 1))
            [[ -f $ruta ]] || faltan=$((faltan + 1))
        done < <(sed -n 's#.*<filename>\(.*\)</filename>.*#\1#p' "$XML_DIR/mate-$g.xml")
    done
    echo "GNOME ve $total fondo(s) de MATE en Configuración → Apariencia → Fondo."
    if (( faltan )); then
        fallo "Faltan $faltan imagen(es) (¿se actualizó o quitó el paquete?): ejecuta ./fondos-mate.sh"
    fi
}

case "$ACCION" in
instalar)
    if ! instalado "$PAQUETE"; then
        echo "Instalando: $PAQUETE"
        sudo dnf install -y "$PAQUETE" || fallo "No se pudo instalar $PAQUETE"
    fi
    registrar
    contar
    ;;
quitar)
    if instalado "$PAQUETE"; then
        # Si el fondo en uso es de MATE, volver al de fábrica antes
        for clave in picture-uri picture-uri-dark; do
            uri=$(gsettings get org.gnome.desktop.background "$clave" | tr -d "'")
            [[ ${uri#file://} == "$IMAGENES"/* ]] || continue
            echo "El fondo en uso ($clave) es de MATE: se vuelve al de fábrica."
            gsettings reset org.gnome.desktop.background "$clave" || fallo "No se pudo restablecer el fondo ($clave)"
        done
        echo "Se desinstalará: $PAQUETE"
        sudo dnf remove -y "$PAQUETE" || fallo "No se pudo desinstalar $PAQUETE"
    else
        echo "No hay fondos de MATE que quitar."
    fi
    registrar   # quita los XML si el paquete ya no está
    ;;
lista)
    if instalado "$PAQUETE"; then echo "  ✓ $PAQUETE"; else echo "    $PAQUETE (sin instalar)"; fi
    contar
    ;;
esac

if (( ${#FALLOS[@]} > 0 )); then
    echo
    echo "Terminado con ${#FALLOS[@]} problema(s):"
    printf '  - %s\n' "${FALLOS[@]}"
    exit 1
fi
echo "Listo."
