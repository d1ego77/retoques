#!/bin/bash
# Fondos de escritorio de KDE Plasma, disponibles en GNOME (Configuración → Apariencia → Fondo).
# Uso:
#   ./fondos-kde.sh               instala los fondos de Plasma 6 (plasma-workspace-wallpapers, ~295 MB)
#   ./fondos-kde.sh full          igual, y además los clásicos de KDE 4 (kde-wallpapers, ~82 MB; también --full)
#   ./fondos-kde.sh --quitar      desinstala los de Plasma (los clásicos se quedan)
#   ./fondos-kde.sh --quitar full desinstala los de Plasma y los clásicos (también --quitar-full)
#   ./fondos-kde.sh --lista       no cambia nada: muestra qué hay instalado y cuántos fondos ve GNOME
# Sin sudo: el script lo pide solo para instalar, desinstalar o copiar.
#
# Los paquetes de KDE dejan cada fondo en /usr/share/wallpapers/NOMBRE/contents/images/ (varias
# resoluciones; images_dark/ si tiene versión oscura) y GNOME no los ve. El script:
#   - enlaza la imagen más grande de cada uno en /usr/share/backgrounds/kde/ (NOMBRE.png y,
#     si existe, NOMBRE-dark.png), junto a los fondos de GNOME
#   - crea /usr/share/gnome-background-properties/kde-PAQUETE.xml para que salgan en Configuración
# Son enlaces, no copias: no ocupa espacio de más. Tras actualizar los paquetes conviene volver
# a ejecutarlo (--lista avisa si algún enlace quedó roto).
# Los fNN-backgrounds-kde de Fedora no se usan: son los mismos fondos que ya instala fondos.sh.

if (( EUID == 0 )); then
    echo "No lo ejecutes con sudo: el fondo en uso se cambiaría en la configuración de root."
    echo "Usa: ./fondos-kde.sh ${*}   (pedirá la contraseña solo cuando haga falta)"
    exit 1
fi

# "paquete nombre-corto": nombre-corto se usa en el XML (kde-NOMBRE.xml)
PLASMA="plasma-workspace-wallpapers plasma"
CLASICOS="kde-wallpapers clasicos"

ORIGEN=/usr/share/wallpapers
DESTINO=/usr/share/backgrounds/kde
XML_DIR=/usr/share/gnome-background-properties

FALLOS=()
fallo() { FALLOS+=("$1"); echo "  ✗ $1"; }
instalado() { rpm -q "$1" >/dev/null 2>&1; }

uso() {
    echo "Uso: ./fondos-kde.sh [full] | --quitar [full] | --lista"
    exit 2
}

ACCION=instalar
FULL=0
for a in "$@"; do
    case "$a" in
        --quitar)      ACCION=quitar ;;
        --quitar-full) ACCION=quitar; FULL=1 ;;
        --lista)       ACCION=lista ;;
        full|--full)   FULL=1 ;;
        *) echo "Opción desconocida: $a"; uso ;;
    esac
done

GRUPOS=("$PLASMA")
(( FULL )) && GRUPOS+=("$CLASICOS")

# fondos_de PAQUETE: carpetas de fondo (ORIGEN/NOMBRE) que instala el paquete
fondos_de() {
    rpm -ql "$1" 2>/dev/null | grep -oE "^$ORIGEN/[^/]+/contents/images/" | sed 's#/contents/images/$##' | sort -u
}

# mayor CARPETA: la imagen apaisada más grande (por el nombre AnchoxAlto.ext); si no hay, la que más pesa
mayor() {
    local f b w h area mejor= max=0
    for f in "$1"/*; do
        [[ -f $f ]] || continue
        b=$(basename "$f")
        if [[ $b =~ ^([0-9]+)x([0-9]+)\. ]]; then
            w=${BASH_REMATCH[1]} h=${BASH_REMATCH[2]}
            (( w >= h )) || continue           # sin las verticales (móvil)
            area=$((w * h))
            (( area > max )) && { max=$area; mejor=$f; }
        fi
    done
    [[ -z $mejor ]] && mejor=$(ls -S "$1"/* 2>/dev/null | head -1)
    echo "$mejor"
}

# nombre_bonito CARPETA: "Name" de metadata.json (Plasma) o metadata.desktop (KDE 4); si no, la carpeta
nombre_bonito() {
    local n=
    # KPlugin.Name (no vale buscar "Name" a secas: los autores también tienen "Name")
    [[ -f $1/metadata.json ]] && n=$(python3 -I -c 'import json,sys; print(json.load(open(sys.argv[1]))["KPlugin"]["Name"])' "$1/metadata.json" 2>/dev/null)
    [[ -z $n && -f $1/metadata.desktop ]] && n=$(sed -n 's/^Name=//p' "$1/metadata.desktop" | head -1)
    [[ -z $n ]] && n=$(basename "$1" | tr '_' ' ')
    echo "$n"
}

xml_escapar() { sed -e 's/&/\&amp;/g' -e 's/</\&lt;/g' -e 's/>/\&gt;/g'; }

# generar DIR: crea en DIR/kde (enlaces) y DIR/xml (kde-*.xml) lo que corresponde a los paquetes instalados
generar() {
    local tmp=$1 g paquete corto carpeta id claro oscuro ext nombre xml n
    mkdir -p "$tmp/kde" "$tmp/xml"
    for g in "$PLASMA" "$CLASICOS"; do
        paquete=${g%% *} corto=${g#* }
        instalado "$paquete" || continue
        xml=$tmp/xml/kde-$corto.xml
        n=0
        {
            echo '<?xml version="1.0"?>'
            echo '<!DOCTYPE wallpapers SYSTEM "gnome-wp-list.dtd">'
            echo "<!-- Generado por fondos-kde.sh a partir de $paquete. No editar: se regenera. -->"
            echo '<wallpapers>'
            while read -r carpeta; do
                claro=$(mayor "$carpeta/contents/images")
                [[ -n $claro ]] || continue
                id=$(basename "$carpeta")
                ext=${claro##*.}
                ln -s "$claro" "$tmp/kde/$id.$ext"
                oscuro=
                if [[ -d $carpeta/contents/images_dark ]]; then
                    oscuro=$(mayor "$carpeta/contents/images_dark")
                    [[ -n $oscuro ]] && ln -s "$oscuro" "$tmp/kde/$id-dark.${oscuro##*.}"
                fi
                nombre=$(nombre_bonito "$carpeta" | xml_escapar)
                echo '  <wallpaper deleted="false">'
                echo "    <name>$nombre (KDE)</name>"
                echo "    <filename>$DESTINO/$id.$ext</filename>"
                [[ -n $oscuro ]] && echo "    <filename-dark>$DESTINO/$id-dark.${oscuro##*.}</filename-dark>"
                echo '    <options>zoom</options>'
                echo '    <shade_type>solid</shade_type>'
                echo '    <pcolor>#000000</pcolor>'
                echo '    <scolor>#000000</scolor>'
                echo '  </wallpaper>'
                n=$((n + 1))
            done < <(fondos_de "$paquete")
            echo '</wallpapers>'
        } > "$xml"
        (( n )) || { rm -f "$xml"; fallo "$paquete está instalado pero no se encontró ningún fondo en $ORIGEN"; }
    done
}

# registrar: deja DESTINO y los XML como corresponde a lo instalado (solo toca el disco si cambia algo)
registrar() {
    local tmp f cambios=0
    tmp=$(mktemp -d)
    generar "$tmp"
    if [[ -n $(ls -A "$tmp/kde") || -e $DESTINO ]]; then
        diff -r --no-dereference "$tmp/kde" "$DESTINO" >/dev/null 2>&1 || cambios=1
    fi
    for f in "$tmp"/xml/kde-*.xml "$XML_DIR"/kde-plasma.xml "$XML_DIR"/kde-clasicos.xml; do
        [[ -e $f ]] || continue
        cmp -s "$tmp/xml/$(basename "$f")" "$XML_DIR/$(basename "$f")" || cambios=1
    done
    if (( cambios )); then
        sudo rm -rf "$DESTINO" "$XML_DIR"/kde-plasma.xml "$XML_DIR"/kde-clasicos.xml || fallo "No se pudo borrar lo anterior"
        if [[ -n $(ls -A "$tmp/kde") ]]; then
            sudo cp -a "$tmp/kde" "$DESTINO" || fallo "No se pudieron crear los enlaces en $DESTINO"
            sudo install -m 644 "$tmp"/xml/kde-*.xml "$XML_DIR"/ || fallo "No se pudieron copiar los XML a $XML_DIR"
        fi
    fi
    rm -rf "$tmp"
}

# contar: cuántos fondos de KDE ve GNOME y cuántos enlaces están rotos
contar() {
    local total=0 rotos=0 f
    for f in "$XML_DIR"/kde-plasma.xml "$XML_DIR"/kde-clasicos.xml; do
        [[ -f $f ]] && total=$((total + $(grep -c '<wallpaper ' "$f")))
    done
    if [[ -d $DESTINO ]]; then
        rotos=$(find "$DESTINO" -xtype l | wc -l)
    fi
    echo "GNOME ve $total fondo(s) de KDE en Configuración → Apariencia → Fondo."
    (( rotos )) && fallo "$rotos enlace(s) roto(s) en $DESTINO (¿se actualizó un paquete?): ejecuta ./fondos-kde.sh"
}

case "$ACCION" in
instalar)
    faltan=()
    for g in "${GRUPOS[@]}"; do
        instalado "${g%% *}" || faltan+=("${g%% *}")
    done
    if (( ${#faltan[@]} )); then
        echo "Instalando: ${faltan[*]}"
        sudo dnf install -y "${faltan[@]}" || fallo "No se pudieron instalar: ${faltan[*]}"
    fi
    registrar
    contar
    (( FULL )) || echo "Los clásicos de KDE 4 no se instalan; para eso: ./fondos-kde.sh full"
    ;;
quitar)
    quitar=()
    for g in "${GRUPOS[@]}"; do
        instalado "${g%% *}" && quitar+=("${g%% *}")
    done
    # Si el fondo en uso es de KDE (y se va a quitar), volver al de fábrica antes
    for clave in picture-uri picture-uri-dark; do
        uri=$(gsettings get org.gnome.desktop.background "$clave" | tr -d "'")
        ruta=${uri#file://}
        [[ $ruta == "$DESTINO"/* || $ruta == "$ORIGEN"/* ]] || continue
        real=$(readlink -f "$ruta")
        dueno=$(rpm -qf --qf '%{name}\n' "$real" 2>/dev/null)
        for p in "${quitar[@]}"; do
            if [[ $dueno == "$p" ]] || [[ ! -e $real ]]; then
                echo "El fondo en uso ($clave) es de $p: se vuelve al de fábrica."
                gsettings reset org.gnome.desktop.background "$clave" || fallo "No se pudo restablecer el fondo ($clave)"
                break
            fi
        done
    done
    if (( ${#quitar[@]} )); then
        echo "Se desinstalarán: ${quitar[*]}"
        sudo dnf remove -y "${quitar[@]}" || fallo "No se pudieron desinstalar: ${quitar[*]}"
    else
        echo "No hay fondos de KDE que quitar."
    fi
    (( FULL )) || ! instalado "${CLASICOS%% *}" || echo "Los clásicos se quedan; para quitarlos también: ./fondos-kde.sh --quitar full"
    registrar   # quita los enlaces y XML de lo desinstalado (y deja los del resto)
    ;;
lista)
    for g in "$PLASMA" "$CLASICOS"; do
        p=${g%% *}
        if instalado "$p"; then
            echo "  ✓ $p ($(fondos_de "$p" | wc -l) fondos)"
        else
            echo "    $p (sin instalar)"
        fi
    done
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
