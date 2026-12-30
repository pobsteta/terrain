#!/usr/bin/env bash
# Test de scripts/version.sh (lancé par `./gradlew test`).
set -uo pipefail
ici="$(cd "$(dirname "$0")" && pwd)"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
cd "$tmp"
git init -q .
git -c user.name=t -c user.email=t@t -c commit.gpgsign=false commit -q --allow-empty -m t
tags() { # remplace tous les tags du dépôt d'essai
  git tag -l | xargs -r git tag -d >/dev/null
  local t; for t in "$@"; do git -c tag.gpgsign=false tag "$t"; done
}
tags v0.7.1 v2026.11.1 v2026.11.2
echec=0
cas() { # code-attendu sortie-attendue version entrée-de-tête commande...
  local attendu="$1" sortie="$2" obtenu code
  printf '%s\n' "$3" > VERSION
  printf '# Journal\n\n## %s\n\ntexte\n\n## v2026.11.2\n' "$4" > CHANGELOG.md
  shift 4
  obtenu=$("$ici/version.sh" "$@" 2>/dev/null); code=$?
  if [ "$code" -ne "$attendu" ] || [ "$obtenu" != "$sortie" ]; then
    echo "ÉCHEC : VERSION=$(cat VERSION) $* → $code « $obtenu » (attendu $attendu « $sortie »)"; echec=1
  fi
}
# contrôle
cas 0 developpement 2026.11.2.9000 "Non publié" controle
cas 0 developpement 2026.11.2.9000 v2026.11.2 controle
cas 0 stable 2026.12.1 v2026.12.1 controle
cas 0 stable 2026.12.1 "v2026.12.1 — 2026-12-30" controle
cas 1 "" 2026.12.1 v2026.11.2 controle          # journal en retard
cas 1 "" 2026.12.1 "Non publié" controle        # journal en retard
cas 1 "" 2026.12.1 v2026.12.10 controle
cas 1 "" 2026.11.2.9001 v2026.11.2 controle
cas 1 "" 2026.01.1 v2026.01.1 controle          # mois avec zéro
cas 1 "" 2026.01.1.9000 v2026.11.2 controle
cas 1 "" v2026.12.1 v2026.12.1 controle
cas 1 "" 2026.12 v2026.12 controle
# décision : <sha> <sha-du-tag|-> <release oui|non>
cas 0 rien    2026.11.2.9000 v2026.11.2 decision aaa - non
cas 0 publier 2026.12.1 v2026.12.1 decision aaa - non
cas 0 release 2026.12.1 v2026.12.1 decision aaa aaa non   # tag posé, release manquante
cas 0 deja    2026.12.1 v2026.12.1 decision aaa aaa oui
cas 0 deja    2026.12.1 v2026.12.1 decision aaa bbb oui
cas 0 avertir 2026.12.1 v2026.12.1 decision aaa bbb non
cas 1 ""      2026.12.1 v2026.11.2 decision aaa - non     # journal en retard
# la suite : dernier tag du mois + 1, au-dessus du plus grand tag calendaire
tags v0.7.1 v2026.12.1
cas 1 "" 2026.12.9 v2026.12.9 controle
cas 1 "" 2026.12.9 v2026.12.9 decision aaa - non
cas 0 stable 2026.12.2 v2026.12.2 controle
tags v2026.12.9
cas 1 "" 2026.12.3 v2026.12.3 controle
cas 0 stable 2026.12.10 v2026.12.10 controle
cas 0 stable 2027.1.1 v2027.1.1 controle      # nouveau mois
cas 1 "" 2027.1.10 v2027.1.10 controle        # nouveau mois : N repart à 1
tags v2027.1.1
cas 1 "" 2026.12.3 v2026.12.3 controle
tags v2026.12.1 v2027.1.1
cas 0 stable 2026.12.1 v2026.12.1 controle    # tag existant : relance, retour
tags
cas 0 stable 2026.12.1 v2026.12.1 controle
cas 1 "" 2026.12.2 v2026.12.2 controle
# notes de release : le corps de l'entrée de tête seulement
cas 0 "
texte" 2026.12.1 v2026.12.1 notes
[ "$echec" -eq 0 ] && echo "version : tous les cas passent"
exit "$echec"
