#!/usr/bin/env bash
# La version du dépôt : fichier VERSION (seule source), entrée de tête de CHANGELOG.md.
# Lancé à la racine du dépôt.
#   version.sh controle                                  → « stable » ou « developpement » ; 1 si refusé
#   version.sh notes                                     → corps de l'entrée de tête de CHANGELOG.md
#   version.sh decision <sha> <sha-du-tag|-> <oui|non>   → rien | publier | release | deja | avertir
#     (<sha-du-tag> : commit du tag v<VERSION>, « - » s'il n'existe pas ; oui|non : la release existe)
set -euo pipefail

refus() { echo "::error::$*" >&2; exit 1; }

# Une version sans tag doit être la suite : au-dessus du plus grand tag calendaire, et
# N = dernier tag du mois + 1 (1 pour un nouveau mois).
suite() { # <version stable>
  local tags dernier a m n da=0 dm=0 dn=0
  tags="$(git tag -l 'v*')"
  grep -qxF "v$1" <<<"$tags" && return
  dernier="$(grep -E '^v[0-9]{4}\.([1-9]|1[0-2])\.[1-9][0-9]*$' <<<"$tags" | sed 's/^v//' |
    sort -t. -k1,1n -k2,2n -k3,3n | tail -n 1 || true)"
  IFS=. read -r a m n <<<"$1"
  [ -z "$dernier" ] || IFS=. read -r da dm dn <<<"$dernier"
  if ((a == da && m == dm)); then
    ((n == dn + 1)) || refus "VERSION $1 refusée : la suite de v$dernier est $a.$m.$((dn + 1))."
  else
    ((a > da || (a == da && m > dm))) || refus "VERSION $1 refusée : antérieure au tag v$dernier."
    ((n == 1)) || refus "VERSION $1 refusée : le premier numéro d'un nouveau mois est $a.$m.1."
  fi
}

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
  suite "$version"
  echo stable
}

case "${1:-}" in
  controle) controle ;;
  notes) awk '/^## / { if (vu) exit; vu = 1; next } vu' CHANGELOG.md ;;
  decision)
    [ "$#" -eq 4 ] || refus "usage : version.sh decision <sha> <sha-du-tag|-> <oui|non>"
    etat="$(controle)"
    if [ "$etat" = developpement ]; then echo rien
    elif [ "$3" = - ]; then echo publier
    elif [ "$4" = oui ]; then echo deja
    elif [ "$3" = "$2" ]; then echo release
    else echo avertir
    fi ;;
  *) refus "usage : version.sh controle | notes | decision <sha> <sha-du-tag|-> <oui|non>" ;;
esac
