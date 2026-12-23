#!/usr/bin/env bash
# Exporte le jeu pour Linux (x86_64) dans build/linux/ : un seul exécutable,
# données comprises.
#
# Usage :
#   ./export_linux.sh            exporte
#   ./export_linux.sh --run      exporte puis lance le jeu
#   ./export_linux.sh --archive  exporte puis crée build/blaspheme-linux.tar.gz
#   ./export_linux.sh --debug    exporte en mode débogage
#
# L'exécutable Godot est pris dans la variable GODOT, sinon dans le PATH
# (godot, godot4), sinon à l'emplacement par défaut ci-dessous.

set -euo pipefail

DEFAULT_GODOT="$HOME/JEUX/GODOT/Godot_v4.7.2-stable_linux.x86_64"
PRESET="Linux"
PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
OUT_DIR="$PROJECT_DIR/build/linux"
BINARY="blaspheme.x86_64"
ARCHIVE="$PROJECT_DIR/build/blaspheme-linux.tar.gz"

run=false
archive=false
mode="--export-release"
template="linux_release.x86_64"

while [[ $# -gt 0 ]]; do
	case "$1" in
		--run)
			run=true
			;;
		--archive)
			archive=true
			;;
		--debug)
			mode="--export-debug"
			template="linux_debug.x86_64"
			;;
		-h|--help)
			sed -n '2,12p' "${BASH_SOURCE[0]}" | sed 's/^# \{0,1\}//'
			exit 0
			;;
		*)
			echo "Option inconnue : $1 (voir --help)" >&2
			exit 2
			;;
	esac
	shift
done

# --- Localisation de Godot ---------------------------------------------------
godot="${GODOT:-}"
if [[ -z "$godot" ]]; then
	godot="$(command -v godot || command -v godot4 || true)"
fi
if [[ -z "$godot" && -x "$DEFAULT_GODOT" ]]; then
	godot="$DEFAULT_GODOT"
fi
if [[ -z "$godot" || ! -x "$godot" ]]; then
	echo "Godot introuvable. Indiquez son chemin : GODOT=/chemin/vers/godot $0" >&2
	exit 1
fi

# --- Vérification des modèles d'export ---------------------------------------
# « 4.7.2.stable.official.ed1daf0bf » -> « 4.7.2.stable »
version="$("$godot" --version | cut -d. -f1-4 | sed 's/\.official$//')"
templates="${XDG_DATA_HOME:-$HOME/.local/share}/godot/export_templates/$version"
if [[ ! -f "$templates/$template" ]]; then
	echo "Modèle d'export Linux absent : $templates/$template" >&2
	echo "Installez-le depuis l'éditeur : Éditeur > Gérer les modèles d'export." >&2
	exit 1
fi

# --- Export -------------------------------------------------------------------
echo "Godot  : $godot ($version)"
echo "Sortie : $OUT_DIR"
rm -rf "$OUT_DIR"
mkdir -p "$OUT_DIR"

log="$(mktemp)"
trap 'rm -f "$log"' EXIT
if ! "$godot" --headless --path "$PROJECT_DIR" "$mode" "$PRESET" "$OUT_DIR/$BINARY" >"$log" 2>&1; then
	cat "$log" >&2
	echo "Échec de l'export." >&2
	exit 1
fi
# Godot peut renvoyer 0 malgré une erreur : on vérifie le fichier produit.
if [[ ! -s "$OUT_DIR/$BINARY" ]]; then
	cat "$log" >&2
	echo "Échec de l'export : $BINARY manquant." >&2
	exit 1
fi
chmod +x "$OUT_DIR/$BINARY"
if grep -qE "^(ERROR|SCRIPT ERROR)" "$log"; then
	echo "Export terminé, mais Godot a signalé des erreurs :" >&2
	grep -E -A1 "^(ERROR|SCRIPT ERROR)" "$log" >&2
fi

echo "Export réussi : build/linux/$BINARY ($(du -h "$OUT_DIR/$BINARY" | cut -f1))"

# --- Archive et lancement ------------------------------------------------------
if $archive; then
	tar -czf "$ARCHIVE" -C "$OUT_DIR" "$BINARY"
	echo "Archive : build/$(basename "$ARCHIVE") ($(du -h "$ARCHIVE" | cut -f1))"
fi
if $run; then
	"$OUT_DIR/$BINARY"
elif ! $archive; then
	echo "Pour jouer : ./build/linux/$BINARY   (ou : ./export_linux.sh --run)"
fi
