#!/usr/bin/env bash
# Run from a trusted environment with Git access to all five private repositories.
set -euo pipefail
umask 077
command -v gitleaks >/dev/null || { echo "Gitleaks >= 8.19 requis" >&2; exit 2; }
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
cd "$tmp"
unset GITLEAKS_CONFIG GITLEAKS_CONFIG_TOML
export GIT_TERMINAL_PROMPT=0
status=0
for name in GG-Project GG-Front GG-API GG-Infra GG-Shared; do
    if ! git clone --quiet --mirror "https://github.com/guillaumeboileaupro/$name.git" "$name" >/dev/null 2>&1 ||
       ! head=$(git -C "$name" rev-parse --verify 'HEAD^{commit}' 2>/dev/null) ||
       [[ $(git -C "$name" rev-parse --is-shallow-repository) != false ]]; then
        echo "$name INCOMPLET - vérifier accès et historique"
        status=2
        continue
    fi
    code=0
    gitleaks git --log-opts="--all --full-history" --redact=100 --exit-code=42 "$name" >/dev/null 2>&1 || code=$?
    case "$code" in
        0) echo "$name $head OK - aucun signal Gitleaks" ;;
        42) echo "$name $head ALERTE - revue privée requise"
            if [[ $status == 0 ]]; then status=1; fi ;;
        *) echo "$name $head INCOMPLET - erreur Gitleaks ($code)"
           status=2 ;;
    esac
done
exit "$status"
