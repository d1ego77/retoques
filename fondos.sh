#!/bin/bash
# Fondos de escritorio de versiones anteriores de Fedora (la versión GNOME de cada uno).
# Uso:
#   ./fondos.sh               instala los fondos oficiales de todas las versiones anteriores
#   ./fondos.sh full          igual, y además los extras (también --full)
#   ./fondos.sh --quitar      desinstala los fondos oficiales (los extras se quedan)
#   ./fondos.sh --quitar full desinstala los oficiales y los extras (también --quitar-full)
#   ./fondos.sh --lista       no cambia nada: muestra cuáles hay y cuáles están instalados
# Sin sudo: el script lo pide solo para instalar o desinstalar.
#
# "Oficial" = el fondo por defecto de cada versión: fNN-backgrounds-gnome (F21 en adelante)
# y los de antes de F21, que tenían nombre en clave (spherical-cow-backgrounds-gnome...).
# "Extras" = los fondos del concurso de cada versión: fNN-backgrounds-extras-gnome (y los de
# nombre en clave). Solo se instalan o quitan con "full".
# Nunca toca los de la versión actual de Fedora ni gnome-backgrounds.

if (( EUID == 0 )); then
    echo "No lo ejecutes con sudo: el fondo en uso se cambiaría en la configuración de root."
    echo "Usa: ./fondos.sh ${*}   (pedirá la contraseña solo cuando haga falta)"
    exit 1
fi

# Versiones anteriores a F21 (con nombre en clave) que siguen en los repositorios
CLAVE_FEDORA=(goddard laughlin lovelock verne beefy-miracle spherical-cow schroedinger-cat)
ACTUAL=$(rpm -E %fedora)

FALLOS=()
fallo() { FALLOS+=("$1"); echo "  ✗ $1"; }

uso() {
    echo "Uso: ./fondos.sh [full] | --quitar [full] | --lista"
    exit 2
}

# Argumentos: acción (instalar / quitar / lista) y si es "full"
ACCION=instalar
FULL=0
for a in "$@"; do
    case "$a" in
        --quitar|--quitar-fondos) ACCION=quitar ;;
        --quitar-full)            ACCION=quitar; FULL=1 ;;
        --lista)                  ACCION=lista ;;
        full|--full)              FULL=1 ;;
        *) echo "Opción desconocida: $a"; uso ;;
    esac
done

# es_fondo TIPO PAQUETE: TIPO "backgrounds" (oficial) o "backgrounds-extras" (extra).
# Solo fNN con NN < versión actual y los de nombre en clave.
es_fondo() {
    local tipo=$1 p=$2 c
    if [[ $p =~ ^f([0-9]+)-$tipo-gnome$ ]]; then
        (( 10#${BASH_REMATCH[1]} < ACTUAL ))
        return
    fi
    for c in "${CLAVE_FEDORA[@]}"; do
        [[ $p == "$c-$tipo-gnome" ]] && return 0
    done
    return 1
}

ordenar() { sort -V; }   # f21, f22, ... f44 en orden numérico

# disponibles TIPO / instalados TIPO
disponibles() {
    dnf repoquery -q --available --qf '%{name}\n' "*-$1-gnome" 2>/dev/null | sort -u \
        | while read -r p; do es_fondo "$1" "$p" && echo "$p"; done | ordenar
}
instalados() {
    rpm -qa --qf '%{name}\n' "*-$1-gnome" | sort -u \
        | while read -r p; do es_fondo "$1" "$p" && echo "$p"; done | ordenar
}

TIPOS=(backgrounds)
(( FULL )) && TIPOS+=(backgrounds-extras)
nombre() { [[ $1 == backgrounds ]] && echo "oficiales" || echo "extras"; }

case "$ACCION" in
instalar)
    faltan=()
    for t in "${TIPOS[@]}"; do
        echo "Buscando fondos $(nombre "$t") de versiones anteriores a Fedora $ACTUAL..."
        mapfile -t todos < <(disponibles "$t")
        if (( ${#todos[@]} == 0 )); then
            fallo "No se encontró ningún fondo $(nombre "$t") en los repositorios (¿sin conexión?)"
            continue
        fi
        n=0
        for p in "${todos[@]}"; do rpm -q "$p" >/dev/null 2>&1 || { faltan+=("$p"); ((n++)); }; done
        echo "  Hay ${#todos[@]} en los repositorios; $n sin instalar."
    done
    if (( ${#faltan[@]} > 0 )); then
        if ! sudo dnf install -y "${faltan[@]}"; then
            echo "Falló la instalación conjunta; probando uno por uno..."
            for p in "${faltan[@]}"; do
                rpm -q "$p" >/dev/null 2>&1 || sudo dnf install -y "$p" || fallo "No se pudo instalar $p"
            done
        fi
    fi
    (( FULL )) || echo "Los extras no se instalan; para eso: ./fondos.sh full"
    echo "Se eligen en Configuración → Apariencia → Fondo."
    ;;
quitar)
    quitar=()
    for t in "${TIPOS[@]}"; do
        mapfile -t -O "${#quitar[@]}" quitar < <(instalados "$t")
    done
    if (( ${#quitar[@]} == 0 )); then
        echo "No hay fondos $( (( FULL )) && echo "oficiales ni extras" || echo "oficiales") anteriores instalados. Nada que quitar."
        exit 0
    fi
    echo "Se desinstalarán (${#quitar[@]}): ${quitar[*]}"
    (( FULL )) || echo "Los extras no se tocan; para quitarlos también: ./fondos.sh --quitar full"

    # Si el fondo en uso es de uno de estos paquetes, volver al de fábrica antes de quitarlo
    # (si no, GNOME se queda con un fondo que ya no existe).
    for clave in picture-uri picture-uri-dark; do
        uri=$(gsettings get org.gnome.desktop.background "$clave" | tr -d "'")
        ruta=${uri#file://}
        [[ $ruta == /* ]] || continue
        dueno=$(rpm -qf --qf '%{name}\n' "$ruta" 2>/dev/null)
        # El archivo puede ser del paquete -base/-single que depende del -gnome: se mira el nombre
        # sin sufijo (f40-backgrounds-base -> f40-backgrounds)
        for p in "${quitar[@]}"; do
            if [[ -n $dueno && ( $dueno == "$p" || ${dueno%-*} == "${p%-gnome}" ) ]]; then
                echo "El fondo en uso ($clave) es de $p: se vuelve al de fábrica."
                gsettings reset org.gnome.desktop.background "$clave" \
                    || fallo "No se pudo restablecer el fondo ($clave)"
                break
            fi
        done
    done

    # dnf quita también los -base/-single que se instalaron como dependencia y ya nadie usa
    sudo dnf remove -y "${quitar[@]}" || fallo "No se pudieron desinstalar: ${quitar[*]}"
    ;;
lista)
    for t in backgrounds backgrounds-extras; do
        echo "Fondos $(nombre "$t") de versiones anteriores a Fedora $ACTUAL (✓ = instalado):"
        mapfile -t todos < <(disponibles "$t")
        for p in "${todos[@]}"; do
            if rpm -q "$p" >/dev/null 2>&1; then echo "  ✓ $p"; else echo "    $p"; fi
        done
        (( ${#todos[@]} > 0 )) || fallo "No se encontró ningún fondo $(nombre "$t") en los repositorios (¿sin conexión?)"
    done
    ;;
esac

if (( ${#FALLOS[@]} > 0 )); then
    echo
    echo "Terminado con ${#FALLOS[@]} problema(s):"
    printf '  - %s\n' "${FALLOS[@]}"
    exit 1
fi
echo "Listo."
