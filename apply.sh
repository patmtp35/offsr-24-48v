#!/usr/bin/env bash
# Clone le dépôt de Seby, applique chaque patch sur SON commit de base, copie les composants patchés dans build/components.
#   offsr   : patches/offsr-24-48v.patch      (base 12fb7b5)
#   bioffsr : patches/bioffsr-12-24-48v.patch (base dcbbcb9, bioffsr réécrit le 07/12/2026)
# OFFSR_REF=main BIOFFSR_REF=main ./apply.sh   pour tester la dernière version amont (le patch peut alors échouer).
set -euo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
OFFSR_REF="${OFFSR_REF:-${UPSTREAM_REF:-12fb7b5}}"
BIOFFSR_REF="${BIOFFSR_REF:-dcbbcb9}"
rm -rf "$HERE/build" && mkdir -p "$HERE/build/components"
git clone https://github.com/SeByDocKy/myESPhome.git "$HERE/build/upstream"
apply_one() {  # composant, référence, fichier patch
  (cd "$HERE/build/upstream" && git checkout --quiet -f "$2" && git clean -fdq components/"$1" && \
    patch -p1 < "$HERE/patches/$3")
  cp -r "$HERE/build/upstream/components/$1" "$HERE/build/components/$1"
  echo "OK : $1 patché ($2) dans $HERE/build/components/$1"
}
apply_one offsr   "$OFFSR_REF"   offsr-24-48v.patch
apply_one bioffsr "$BIOFFSR_REF" bioffsr-12-24-48v.patch
