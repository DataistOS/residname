#!/usr/bin/env bash
#
# Validates and delivers Archify architecture JSON views as HTML artifacts,
# generates an index page for delivered views, and prints a build summary.
#
# Usage:
#   archify-build.sh [repo_dir]
#
# Arguments:
#   repo_dir  Optional path to the target repository root. Defaults to the
#             repository root inferred three levels above this script.
#
# Environment Variables:
#   ARCHIFY_CLI      Explicit path to archify.mjs (overrides auto-discovery).
#   ARCHIFY_QUALITY  Archify quality profile. Defaults to "showcase".
#   NO_COLOR         Disables ANSI color escape sequences when non-empty.

set -u

# Prints a formatted header banner for the build pipeline run.
# Globals: C_BOLD, C_CYAN, C_DIM, C_RESET
# Arguments: $1 (repo_dir), $2 (quality), $3 (cli_path)
print_banner() {
  printf '\n%s============================================================%s\n' "$C_BOLD$C_CYAN" "$C_RESET"
  printf '%s  Archify Architecture Build Pipeline%s\n' "$C_BOLD$C_CYAN" "$C_RESET"
  printf '%s============================================================%s\n' "$C_BOLD$C_CYAN" "$C_RESET"
  printf '  %sRepository :%s %s\n' "$C_DIM" "$C_RESET" "$1"
  printf '  %sQuality    :%s %s\n' "$C_DIM" "$C_RESET" "$2"
  printf '  %sCLI Entry  :%s %s\n' "$C_DIM" "$C_RESET" "$3"
  printf '%s------------------------------------------------------------%s\n\n' "$C_DIM" "$C_RESET"
}

# Prints a summary report of per-view results, counts, index path, and elapsed time.
# Globals: C_BOLD, C_CYAN, C_DIM, C_GREEN, C_RED, C_RESET, VIEW_NAMES, VIEW_STATUSES
# Arguments: $1 (html_dir), $2 (total), $3 (succeeded), $4 (failed), $5 (elapsed), $6 (index_status)
print_summary() {
  printf '\n%s============================================================%s\n' "$C_BOLD$C_CYAN" "$C_RESET"
  printf '%s  Build Summary Report%s\n' "$C_BOLD$C_CYAN" "$C_RESET"
  printf '%s============================================================%s\n' "$C_BOLD$C_CYAN" "$C_RESET"
  local i
  for i in "${!VIEW_NAMES[@]}"; do
    if [[ "${VIEW_STATUSES[$i]}" == "OK" ]]; then
      printf '  %s[OK]%s   %-28s -> %s.html\n' "$C_GREEN$C_BOLD" "$C_RESET" "${VIEW_NAMES[$i]}" "${VIEW_NAMES[$i]}"
    else
      printf '  %s[FAIL]%s %-28s -> %s\n' "$C_RED$C_BOLD" "$C_RESET" "${VIEW_NAMES[$i]}" "${VIEW_STATUSES[$i]}"
    fi
  done
  printf '%s------------------------------------------------------------%s\n' "$C_DIM" "$C_RESET"
  printf '  %sTotal Views :%s %d\n' "$C_DIM" "$C_RESET" "$2"
  printf '  %sSucceeded   :%s %s%d%s\n' "$C_DIM" "$C_RESET" "$C_GREEN" "$3" "$C_RESET"
  printf '  %sFailed      :%s %d\n' "$C_DIM" "$C_RESET" "$4"
  printf '  %sIndex Page  :%s %s\n' "$C_DIM" "$C_RESET" "$6"
  printf '  %sOutput Dir  :%s %s\n' "$C_DIM" "$C_RESET" "$1"
  printf '  %sDuration    :%s %ss\n' "$C_DIM" "$C_RESET" "$5"
  printf '%s============================================================%s\n\n' "$C_BOLD$C_CYAN" "$C_RESET"
}

# Resolves the path to archify.mjs via env override, PATH, ancestors, or $HOME.
# Globals: ARCHIFY_CLI, HOME
# Arguments: $1 (search_root)
# Outputs: Canonical path to archify.mjs on stdout.
find_archify_cli() {
  local search_root="$1"
  if [[ -n "${ARCHIFY_CLI:-}" && -f "${ARCHIFY_CLI}" ]]; then
    (cd "$(dirname "${ARCHIFY_CLI}")" && printf '%s/%s\n' "$(pwd)" "$(basename "${ARCHIFY_CLI}")")
    return 0
  fi
  command -v archify 2>/dev/null && return 0
  local dir="$search_root"
  while [[ -n "$dir" && "$dir" != "/" ]]; do
    [[ -f "$dir/archify/bin/archify.mjs" ]] && { printf '%s\n' "$dir/archify/bin/archify.mjs"; return 0; }
    [[ -f "$dir/bin/archify.mjs" ]] && { printf '%s\n' "$dir/bin/archify.mjs"; return 0; }
    dir="$(dirname "$dir")"
  done
  [[ -n "${HOME:-}" && -d "$HOME" ]] && find "$HOME" -maxdepth 6 -name "archify.mjs" 2>/dev/null | head -n 1
}

# Configure ANSI color codes when output is an interactive TTY and NO_COLOR is unset.
if [[ -z "${NO_COLOR:-}" && -t 1 ]]; then
  C_RESET=$'\033[0m'; C_BOLD=$'\033[1m'; C_DIM=$'\033[2m'
  C_RED=$'\033[31m'; C_GREEN=$'\033[32m'; C_YELLOW=$'\033[33m'; C_CYAN=$'\033[36m'
else
  C_RESET=""; C_BOLD=""; C_DIM=""; C_RED=""; C_GREEN=""; C_YELLOW=""; C_CYAN=""
fi

# Resolve repository, quality profile, and Archify source/output directories.
START_TS="${SECONDS:-0}"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DEFAULT_REPO_DIR="$(cd "$SCRIPT_DIR/../../.." && pwd)"
REPO_DIR="$(cd "${1:-$DEFAULT_REPO_DIR}" && pwd)"
QUALITY="${ARCHIFY_QUALITY:-showcase}"
JSON_DIR="$REPO_DIR/docs/architecture/archify/json"
HTML_DIR="$REPO_DIR/docs/architecture/archify/html"
ARCHIFY_CLI="$(find_archify_cli "$REPO_DIR")"

# Fail fast if required CLI or input directories are unavailable.
[[ -z "$ARCHIFY_CLI" || ! -f "$ARCHIFY_CLI" ]] && { echo "Error: archify.mjs not found." >&2; exit 1; }
[[ ! -d "$JSON_DIR" ]] && { echo "Error: JSON dir not found: $JSON_DIR" >&2; exit 1; }

mkdir -p "$HTML_DIR"
print_banner "$REPO_DIR" "$QUALITY" "$ARCHIFY_CLI"

# Validate and deliver each *.architecture.json view into HTML_DIR.
VIEW_NAMES=(); VIEW_STATUSES=(); TOTAL_VIEWS=0; SUCCEEDED_VIEWS=0; FAILED_VIEWS=0; PIPELINE_EXIT_CODE=0

for src in "$JSON_DIR"/*.architecture.json; do
  [[ -e "$src" ]] || continue
  base="$(basename "$src" .architecture.json)"
  out="$HTML_DIR/${base}.html"
  TOTAL_VIEWS=$((TOTAL_VIEWS + 1))
  VIEW_NAMES+=("$base")
  if ! node "$ARCHIFY_CLI" validate architecture "$src" --quality "$QUALITY" --json; then
    VIEW_STATUSES+=("validate failed"); FAILED_VIEWS=$((FAILED_VIEWS + 1)); PIPELINE_EXIT_CODE=1; continue
  fi
  if ! node "$ARCHIFY_CLI" deliver architecture "$src" "$out" --quality "$QUALITY" --json; then
    VIEW_STATUSES+=("deliver failed"); FAILED_VIEWS=$((FAILED_VIEWS + 1)); PIPELINE_EXIT_CODE=1; continue
  fi
  VIEW_STATUSES+=("OK"); SUCCEEDED_VIEWS=$((SUCCEEDED_VIEWS + 1))
done

# Generate index.html listing all delivered HTML views.
INDEX_STATUS="skipped"
if python3 - "$JSON_DIR" "$HTML_DIR" <<'PY'
"""Generates an index.html page linking delivered Archify HTML views."""

import glob, html, json, os, sys

SUFFIX = ".architecture.json"
TPL = """<!doctype html><html lang="en"><head><meta charset="utf-8"/><meta name="viewport" content="width=device-width,initial-scale=1"/><title>Architecture Views Index</title><style>:root{color-scheme:dark;--bg:#0b0f17;--panel:#121826;--border:#243047;--text:#e6edf7;--muted:#93a4be;--accent:#38bdf8}*{box-sizing:border-box}body{margin:0;padding:32px 20px;font-family:ui-sans-serif,system-ui,sans-serif;background:var(--bg);color:var(--text)}.wrap{max-width:960px;margin:0 auto}h1{margin:0 0 8px;font-size:24px}p.lead{margin:0 0 24px;color:var(--muted);font-size:14px}.grid{display:grid;grid-template-columns:repeat(auto-fit,minmax(270px,1fr));gap:14px}.card{display:block;text-decoration:none;color:inherit;background:var(--panel);border:1px solid var(--border);border-radius:12px;padding:16px}.card:hover{border-color:var(--accent)}.slug{font-size:12px;color:var(--accent);margin-bottom:6px;font-family:monospace}.title{font-size:16px;font-weight:600;margin-bottom:6px}.sub{font-size:13px;color:var(--muted)}</style></head><body><div class="wrap"><h1>Architecture Views</h1><p class="lead">Generated Archify HTML views (__VIEW_COUNT__ views)</p><div class="grid">__CARDS__</div></div></body></html>"""


def build_index(json_dir, html_dir):
  """Builds index.html in html_dir for views present in both directories."""
  entries = []
  for p in sorted(glob.glob(os.path.join(json_dir, "*" + SUFFIX))):
    base = os.path.basename(p)[: -len(SUFFIX)]
    hf = base + ".html"
    if not os.path.exists(os.path.join(html_dir, hf)):
      continue
    meta = json.load(open(p, encoding="utf-8")).get("meta") or {}
    entries.append(
        (base, hf, str(meta.get("title") or base), str(meta.get("subtitle") or ""))
    )
  cards = [
      f'<a class="card" href="{html.escape(hf)}" target="_blank" rel="noopener"><div class="slug">{html.escape(b)} · {html.escape(hf)}</div><div class="title">{html.escape(t)}</div><div class="sub">{html.escape(s)}</div></a>'
      for b, hf, t, s in entries
  ]
  out_path = os.path.join(html_dir, "index.html")
  open(out_path, "w", encoding="utf-8").write(
      TPL.replace("__VIEW_COUNT__", str(len(entries))).replace(
          "__CARDS__", "".join(cards)
      )
  )
  print(f"{out_path} ({len(entries)} views)")


if __name__ == "__main__":
  build_index(sys.argv[1], sys.argv[2])
PY
then
  INDEX_STATUS="$HTML_DIR/index.html"
else
  INDEX_STATUS="failed"; PIPELINE_EXIT_CODE=1
fi

print_summary "$HTML_DIR" "$TOTAL_VIEWS" "$SUCCEEDED_VIEWS" "$FAILED_VIEWS" "$((${SECONDS:-0} - START_TS))" "$INDEX_STATUS"
exit "$PIPELINE_EXIT_CODE"