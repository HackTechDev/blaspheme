#!/usr/bin/env bash
# Met à jour le site web du jeu : exporte les versions Web et Linux, copie la
# première dans jeu/ et l'archive de la seconde dans downloads/ (l'ancienne est
# retirée), refait SHA256SUMS, et remplace dans la page le nom de l'archive,
# les tailles et la date de version. Les textes et les images ne changent pas.
#
# Usage :
#   ./build_website.sh                 exporte et met le site à jour
#   ./build_website.sh --no-export     reprend les exports déjà présents dans build/
#   ./build_website.sh --commit        commite ensuite le site (sans rien pousser)
#   ./build_website.sh --serve [port]  sert ensuite le site en local (port 8000 par défaut)
#
# Le site est cherché dans la variable BLASPHEME_WEBSITE, sinon dans
# ../blaspheme_website à côté du projet. Godot : voir export_web.sh.

set -euo pipefail

PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SITE="${BLASPHEME_WEBSITE:-$PROJECT_DIR/../blaspheme_website}"
WEB_DIR="$PROJECT_DIR/build/web"
ARCHIVE="$PROJECT_DIR/build/blaspheme-linux.tar.gz"
MONTHS=(janvier février mars avril mai juin juillet août septembre octobre novembre décembre)
NAME_PATTERN='Blaspheme-linux-[0-9]{4}-[0-9]{2}-[0-9]{2}\.tar\.gz'

export_game=true
commit=false
serve=false
port=8000

while [[ $# -gt 0 ]]; do
	case "$1" in
		--no-export)
			export_game=false
			;;
		--commit)
			commit=true
			;;
		--serve)
			serve=true
			if [[ "${2:-}" =~ ^[0-9]+$ ]]; then
				port="$2"
				shift
			fi
			;;
		-h|--help)
			sed -n '2,14p' "${BASH_SOURCE[0]}" | sed 's/^# \{0,1\}//'
			exit 0
			;;
		*)
			echo "Option inconnue : $1 (voir --help)" >&2
			exit 2
			;;
	esac
	shift
done

die() {
	echo "$1" >&2
	exit 1
}

# Taille en Mo (millions d'octets), arrondie.
megabytes() {
	echo "$((($1 + 500000) / 1000000))"
}

# --- Vérification du site (avant de perdre du temps à exporter) -------------------
for file in index.html site.js; do
	[[ -f "$SITE/$file" ]] || die "Site introuvable : $SITE/$file (indiquez son dossier par BLASPHEME_WEBSITE)"
done
SITE="$(cd "$SITE" && pwd)"
if $commit; then
	[[ "$(git -C "$SITE" rev-parse --show-toplevel 2>/dev/null)" == "$SITE" ]] || die "--commit : $SITE n'est pas un dépôt git."
fi
# Chaque texte à remplacer doit s'y trouver, sinon la page garderait en
# silence une ancienne version.
for pattern in "downloads/$NAME_PATTERN" 'tar\.gz, [0-9]+ Mo' 'Environ [0-9]+ Mo' 'version du [0-9]+(er)? [^ ]+ [0-9]{4}'; do
	grep -qE -- "$pattern" "$SITE/index.html" || die "Texte attendu absent de $SITE/index.html : $pattern"
done

# --- Export -----------------------------------------------------------------------
if $export_game; then
	"$PROJECT_DIR/export_web.sh"
	"$PROJECT_DIR/export_linux.sh" --archive
fi
for file in index.html index.js index.wasm index.pck; do
	[[ -s "$WEB_DIR/$file" ]] || die "Export Web absent ou incomplet : build/web/$file (relancez sans --no-export)"
done
tar -tzf "$ARCHIVE" >/dev/null 2>&1 || die "Archive Linux absente ou illisible : $ARCHIVE (relancez sans --no-export)"

# Date des exports : aujourd'hui, ou celle de l'archive avec --no-export.
read -r year month day <<<"$(date -r "$ARCHIVE" '+%Y %m %d')"
name="Blaspheme-linux-$year-$month-$day.tar.gz"
day_text="$((10#$day))"
[[ "$day_text" == "1" ]] && day_text="1er"
date_text="$day_text ${MONTHS[$((10#$month - 1))]} $year"

# --- Jeu dans le navigateur ---------------------------------------------------------
# Seuls les fichiers de l'export (index.*) sont remplacés ; les .import sont des
# restes de l'éditeur.
mkdir -p "$SITE/jeu" "$SITE/downloads"
rm -f "$SITE"/jeu/index.*
find "$WEB_DIR" -maxdepth 1 -type f -name 'index.*' ! -name '*.import' -exec cp -t "$SITE/jeu" {} +
web_size="$(megabytes "$(cat "$SITE"/jeu/index.{wasm,pck,js} | wc -c)")"

# --- Archive Linux et empreinte -------------------------------------------------------
cp "$ARCHIVE" "$SITE/downloads/$name"
for old in "$SITE"/downloads/Blaspheme-linux-*.tar.gz; do
	if [[ "$(basename "$old")" != "$name" ]]; then
		rm -f "$old"
	fi
done
(cd "$SITE/downloads" && sha256sum "$name" >SHA256SUMS)
linux_size="$(megabytes "$(stat -c %s "$ARCHIVE")")"

# --- Page ---------------------------------------------------------------------------
sed -E -i \
	-e "s/$NAME_PATTERN/$name/g" \
	-e "s/(tar\.gz, )[0-9]+ Mo/\1$linux_size Mo/" \
	-e "s/(Environ )[0-9]+ Mo/\1$web_size Mo/" \
	-e "s/(version du )[0-9]+(er)? [^ ]+ [0-9]{4}/\1$date_text/" \
	"$SITE/index.html"
sed -E -i -e "s/(Le jeu \()[0-9]+ Mo/\1$web_size Mo/" "$SITE/site.js"

echo
echo "Site mis à jour : $SITE"
echo "  Version du $date_text ; Web : $web_size Mo ; $name : $linux_size Mo"

# --- Commit du site ---------------------------------------------------------------------
if $commit; then
	paths=(index.html site.js downloads/SHA256SUMS jeu)
	git -C "$SITE" add -- "${paths[@]}"
	if git -C "$SITE" diff --cached --quiet -- "${paths[@]}"; then
		echo "Dépôt du site : rien à commiter."
	else
		version="$(git -C "$PROJECT_DIR" rev-parse --short HEAD)"
		[[ -z "$(git -C "$PROJECT_DIR" status --porcelain)" ]] || version="$version + modifications non commitées"
		git -C "$SITE" commit -q -m "Jeu : version du $date_text ($version)" -- "${paths[@]}"
		echo "Dépôt du site : commit $(git -C "$SITE" rev-parse --short HEAD) (non poussé)."
	fi
fi

# --- Service local ------------------------------------------------------------------------
if $serve; then
	echo "Site disponible sur http://localhost:$port (Ctrl+C pour arrêter)"
	exec python3 -m http.server "$port" --bind 127.0.0.1 --directory "$SITE"
fi
