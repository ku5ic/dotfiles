#!/usr/bin/env bash
set -euo pipefail
shopt -s inherit_errexit

# asdf-prune
#
# Uninstalls old asdf tool versions. For each tool it keeps the newest version
# of each of the N newest release lines (a line is a major, a minor, or every
# single version), every version pinned in $TOOL_VERSIONS_FILE (default
# ~/.tool-versions), and the version asdf marks current in this directory.
#
# Default behavior is dry run. Pass --apply to uninstall.
#
# Requires: asdf (>= 0.16), sort with -V.

TOOL_VERSIONS_FILE="${TOOL_VERSIONS_FILE:-$HOME/.tool-versions}"
KEEP=1
BY="patch"
APPLY=0
TOOLS=()

usage() {
  cat <<'EOF'
Usage: asdf-prune [options] [tool...]

Options:
  -k, --keep N       Keep the N newest release lines of each tool (default 1).
                     0 keeps only the current and pinned versions.
  -b, --by LEVEL     What a release line is: major, minor, or patch (default
                     patch, every version its own line). Each kept line keeps
                     only its newest version.
  -a, --apply        Uninstall the stale versions.
  -h, --help         Show this help.

Versions pinned in ~/.tool-versions and the version asdf marks current are
always kept. With no tools named, every installed plugin is pruned.
Without --apply the script prints what it would uninstall and exits 0.

Examples:
  asdf-prune --by major --keep 2   nodejs 26.15.0 and 24.19.0 stay
  asdf-prune --by minor --keep 2   python 3.15.3 and 3.14.7 stay
  asdf-prune --keep 0              only current and pinned versions stay
EOF
}

while [[ $# -gt 0 ]]; do
  case "$1" in
  -k | --keep)
    KEEP="${2:-}"
    if [[ ! "$KEEP" =~ ^[0-9]+$ ]]; then
      echo "error: --keep needs a number" >&2
      exit 2
    fi
    shift 2
    ;;
  -b | --by)
    BY="${2:-}"
    if [[ ! "$BY" =~ ^(major|minor|patch)$ ]]; then
      echo "error: --by needs major, minor, or patch" >&2
      exit 2
    fi
    shift 2
    ;;
  -a | --apply)
    APPLY=1
    shift
    ;;
  -h | --help)
    usage
    exit 0
    ;;
  -*)
    echo "unknown flag: $1" >&2
    usage >&2
    exit 2
    ;;
  *)
    TOOLS+=("$1")
    shift
    ;;
  esac
done

pinned_versions() {
  [[ -f "$TOOL_VERSIONS_FILE" ]] || return 0
  awk -v tool="$1" '$1 == tool { for (i = 2; i <= NF; i++) print $i }' "$TOOL_VERSIONS_FILE"
}

# Prints the release line a version belongs to at the --by level.
line_of() {
  local major minor
  IFS=. read -r major minor _ <<<"$1"
  case "$BY" in
  major) printf '%s\n' "$major" ;;
  minor) printf '%s\n' "$major.$minor" ;;
  patch) printf '%s\n' "$1" ;;
  esac
}

# Prints the installed versions of a tool that nothing keeps, newest first.
stale_versions() {
  local tool="$1" listing version line kept_lines=0
  local -a installed
  local -A protected=() seen=()

  listing="$(asdf list "$tool")"
  mapfile -t installed < <(tr -d ' *' <<<"$listing" | sort -rV)

  while IFS= read -r version; do
    [[ -n "$version" ]] && protected["$version"]=1
  done < <(
    sed -n 's/^ *\*//p' <<<"$listing"
    pinned_versions "$tool"
  )

  for version in "${installed[@]}"; do
    [[ -n "$version" ]] || continue
    line="$(line_of "$version")"
    if [[ -z "${seen[$line]:-}" ]]; then
      seen["$line"]=1
      if [[ $kept_lines -lt $KEEP ]]; then
        kept_lines=$((kept_lines + 1))
        continue
      fi
    fi
    [[ -n "${protected[$version]:-}" ]] || printf '%s\n' "$version"
  done
}

if [[ ${#TOOLS[@]} -eq 0 ]]; then
  mapfile -t TOOLS < <(asdf plugin list)
fi

stale_count=0
for tool in "${TOOLS[@]}"; do
  stale="$(stale_versions "$tool")"
  [[ -n "$stale" ]] || continue
  while IFS= read -r version; do
    stale_count=$((stale_count + 1))
    if [[ $APPLY -eq 1 ]]; then
      echo "uninstalling $tool $version"
      asdf uninstall "$tool" "$version"
    else
      echo "would uninstall $tool $version"
    fi
  done <<<"$stale"
done

if [[ $stale_count -eq 0 ]]; then
  echo "nothing to prune"
elif [[ $APPLY -eq 0 ]]; then
  echo
  echo "dry run. pass --apply to uninstall."
fi
