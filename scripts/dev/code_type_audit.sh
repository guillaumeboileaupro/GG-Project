#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
cd "${ROOT_DIR}"

red() { printf '\033[0;31m%s\033[0m\n' "$*"; }
green() { printf '\033[0;32m%s\033[0m\n' "$*"; }
yellow() { printf '\033[0;33m%s\033[0m\n' "$*"; }

STRICT_AS="${TYPE_AUDIT_STRICT_AS:-0}"
EXIT_ON_FINDINGS="${TYPE_AUDIT_EXIT_ON_FINDINGS:-1}"
REPORT_ONLY="${TYPE_AUDIT_REPORT_ONLY:-0}"

is_code_path() {
  local line="$1"
  if [[ "${line}" =~ \.spec\.[jt]sx?: ]] || [[ "${line}" =~ \.test\.[jt]sx?: ]]; then
    return 1
  fi
  return 0
}

filter_hits() {
  while IFS= read -r line; do
    [[ -z "${line}" ]] && continue
    local content="${line#*:*:}"
    if [[ "${content}" =~ ^[[:space:]]*// ]] || [[ "${content}" =~ ^[[:space:]]*/\* ]] || [[ "${content}" =~ ^[[:space:]]*\* ]]; then
      continue
    fi
    if is_code_path "${line}"; then
      printf '%s\n' "${line}"
    fi
  done
}

is_legit_as_content() {
  local content="$1"

  # Explicit per-line allow marker for reviewed casts.
  if [[ "${content}" =~ type-audit:allow-as ]]; then
    return 0
  fi

  # Import/export aliasing is not a type assertion risk.
  if [[ "${content}" =~ ^[[:space:]]*import[[:space:]].*[[:space:]]as[[:space:]].*[[:space:]]from[[:space:]] ]]; then
    return 0
  fi
  if [[ "${content}" =~ ^[[:space:]]*export[[:space:]]*\{.*[[:space:]]as[[:space:]].*\} ]]; then
    return 0
  fi

  # Const assertions are intentional narrowing.
  if [[ "${content}" =~ [[:space:]]as[[:space:]]+const([[:space:]]|$) ]]; then
    return 0
  fi

  # Common DOM event/element casts in UI code.
  if [[ "${content}" =~ [[:space:]]as[[:space:]]+HTML[A-Za-z0-9_]+([[:space:][:punct:]]|$) ]]; then
    return 0
  fi
  if [[ "${content}" =~ [[:space:]]as[[:space:]]+(HTMLElement|SVGElement|Element|Node)([[:space:][:punct:]]|$) ]]; then
    return 0
  fi

  # Standard Node/Express typing adapters.
  if [[ "${content}" =~ [[:space:]]as[[:space:]]+NodeJS\.ErrnoException([[:space:][:punct:]]|$) ]]; then
    return 0
  fi
  if [[ "${content}" =~ [[:space:]]as[[:space:]]+Request([[:space:][:punct:]]|$) ]]; then
    return 0
  fi

  # JSON/object-shape bridge casts (tracked by unknown audit separately).
  if [[ "${content}" =~ [[:space:]]as[[:space:]]+Record\< ]]; then
    return 0
  fi

  # Narrowing after inline typeof guard.
  if [[ "${content}" =~ typeof.*===[[:space:]]*[\"']string[\"'].*[[:space:]]as[[:space:]]+string([[:space:][:punct:]]|$) ]]; then
    return 0
  fi
  if [[ "${content}" =~ typeof.*===[[:space:]]*[\"']number[\"'].*[[:space:]]as[[:space:]]+number([[:space:][:punct:]]|$) ]]; then
    return 0
  fi

  return 1
}

filter_legit_as_hits() {
  while IFS= read -r line; do
    [[ -z "${line}" ]] && continue
    local content="${line#*:*:}"
    if is_legit_as_content "${content}"; then
      continue
    fi
    printf '%s\n' "${line}"
  done
}

roots=("$@")
if [[ ${#roots[@]} -eq 0 ]]; then
  candidates=(
    "personal-cloud-api/src"
    "personal-cloud-front/src"
    "personal-cloud-shared/src"
  )
  for candidate in "${candidates[@]}"; do
    [[ -d "${candidate}" ]] && roots+=("${candidate}")
  done
fi

if [[ ${#roots[@]} -eq 0 ]]; then
  yellow "No source directories found to audit."
  exit 0
fi

echo "== Type Hygiene Audit =="
echo "Roots: ${roots[*]}"
echo

any_hits_raw="$(
  rg -n \
    --no-heading \
    --glob '!**/node_modules/**' \
    --glob '*.ts' --glob '*.tsx' --glob '*.js' --glob '*.jsx' --glob '*.mjs' --glob '*.cjs' --glob '*.html' \
    '(:[[:space:]]*any\b|<any>|\bas[[:space:]]+any\b|\$any\()' \
    "${roots[@]}" || true
)"

as_hits_raw="$(
  if [[ "${STRICT_AS}" == "1" ]]; then
    rg -n \
      --no-heading \
      --glob '!**/node_modules/**' \
      --glob '*.ts' --glob '*.tsx' --glob '*.js' --glob '*.jsx' --glob '*.mjs' --glob '*.cjs' \
      '\bas[[:space:]]+[A-Za-z_{(]' \
      "${roots[@]}" || true
  fi
)"

unknown_hits_raw="$(
  rg -n \
    --no-heading \
    --glob '!**/node_modules/**' \
    --glob '*.ts' --glob '*.tsx' --glob '*.js' --glob '*.jsx' --glob '*.mjs' --glob '*.cjs' \
    '(:[[:space:]]*unknown\b([[:space:]]*([=,);}\]|&|>|\||<|\[]|$))|<\s*unknown\s*>|\bas[[:space:]]+unknown\b|Record<[^>]*\bunknown\b[^>]*>|Promise<[^>]*\bunknown\b[^>]*>)' \
    "${roots[@]}" || true
)"

any_hits="$(printf '%s\n' "${any_hits_raw}" | filter_hits)"
as_hits="$(printf '%s\n' "${as_hits_raw}" | filter_hits | filter_legit_as_hits)"
unknown_hits="$(printf '%s\n' "${unknown_hits_raw}" | filter_hits)"

any_count=0
as_count=0
unknown_count=0

if [[ -n "${any_hits}" ]]; then
  any_count="$(printf '%s\n' "${any_hits}" | sed '/^$/d' | wc -l | tr -d ' ')"
fi
if [[ -n "${as_hits}" ]]; then
  as_count="$(printf '%s\n' "${as_hits}" | sed '/^$/d' | wc -l | tr -d ' ')"
fi
if [[ -n "${unknown_hits}" ]]; then
  unknown_count="$(printf '%s\n' "${unknown_hits}" | sed '/^$/d' | wc -l | tr -d ' ')"
fi

hard_fail=0
soft_fail=0
warning_only=0
block_any=0
block_unknown=0

if [[ "${any_count}" -gt 0 ]]; then
  red "NOT NORMAL: forbidden any usage detected (${any_count})"
  printf '%s\n' "${any_hits}"
  echo
  # "any" is always blocking, even in local non-blocking mode.
  hard_fail=1
  block_any=1
else
  green "OK: no forbidden any usage found"
fi

if [[ "${as_count}" -gt 0 ]]; then
  red "NOT NORMAL: as assertions detected (${as_count})"
  printf '%s\n' "${as_hits}"
  echo
  if [[ "${EXIT_ON_FINDINGS}" == "1" ]]; then
    soft_fail=1
  else
    warning_only=1
  fi
else
  if [[ "${STRICT_AS}" == "1" ]]; then
    green "OK: no as assertions found"
  else
    green "OK: strict 'as' check disabled (set TYPE_AUDIT_STRICT_AS=1 or use make type-audit-strict)"
  fi
fi

if [[ "${unknown_count}" -gt 0 ]]; then
  red "NOT NORMAL: unknown usages detected (${unknown_count})"
  printf '%s\n' "${unknown_hits}"
  echo
  # "unknown" is also blocking in every mode.
  hard_fail=1
  block_unknown=1
else
  green "OK: no unknown usages found"
fi

if [[ "${REPORT_ONLY}" == "1" ]] && { [[ "${hard_fail}" -ne 0 ]] || [[ "${soft_fail}" -ne 0 ]] || [[ "${warning_only}" -ne 0 ]]; }; then
  yellow "Type hygiene audit found issues (report-only mode)."
  exit 0
fi

if [[ "${hard_fail}" -ne 0 ]]; then
  if [[ "${block_any}" -eq 1 && "${block_unknown}" -eq 1 ]]; then
    red "Type hygiene audit failed (forbidden any/unknown usage)."
  elif [[ "${block_any}" -eq 1 ]]; then
    red "Type hygiene audit failed (forbidden any usage)."
  else
    red "Type hygiene audit failed (forbidden unknown usage)."
  fi
  exit 1
fi

if [[ "${soft_fail}" -ne 0 ]]; then
  red "Type hygiene audit failed."
  exit 1
fi

if [[ "${warning_only}" -ne 0 ]]; then
  yellow "Type hygiene audit found issues (non-blocking mode, except any/unknown)."
  exit 0
fi

green "Type hygiene audit passed."
