#!/usr/bin/env bash
# La version du dépôt : fichier VERSION (seule source), entrée de tête de CHANGELOG.md.
# Lancé à la racine du dépôt.
#   version.sh controle                                  → « stable » ou « developpement » ; 1 si refusé
#   version.sh decision <sha> <sha-du-tag|-> <oui|non>   → rien | publier | release | deja | avertir
#     (<sha-du-tag> : commit du tag v<VERSION>, « - » s'il n'existe pas ; oui|non : la release existe)
set -euo pipefail

refus() { echo "::error::$*" >&2; exit 1; }

controle() {
  local version tete
  version="$(cat VERSION)"
  if [[ "$version" =~ ^[0-9]{4}\.([1-9]|1[0-2])\.[1-9][0-9]*\.9000$ ]]; then
    echo developpement
    return
  fi
  [[ "$version" =~ ^[0-9]{4}\.([1-9]|1[0-2])\.[1-9][0-9]*$ ]] ||
    refus "VERSION « $version » refusée : attendu AAAA.M.N ou AAAA.M.N.9000 (mois sans zéro)."
  tete="$(awk '/^## / { print $2; exit }' CHANGELOG.md)"
  [ "$tete" = "v$version" ] ||
    refus "VERSION $version est stable mais l'entrée en tête de CHANGELOG.md est « $tete » (attendu v$version)."
  echo stable
}

case "${1:-}" in
  controle) controle ;;
  decision)
    [ "$#" -eq 4 ] || refus "usage : version.sh decision <sha> <sha-du-tag|-> <oui|non>"
    etat="$(controle)"
    if [ "$etat" = developpement ]; then echo rien
    elif [ "$3" = - ]; then echo publier
    elif [ "$4" = oui ]; then echo deja
    elif [ "$3" = "$2" ]; then echo release
    else echo avertir
    fi ;;
  *) refus "usage : version.sh controle | decision <sha> <sha-du-tag|-> <oui|non>" ;;
esac
