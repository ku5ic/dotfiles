#!/usr/bin/env bash
# Opens revdiff in a tmux popup, or a WezTerm split outside tmux, and prints
# its annotations, for the rd skill.
set -euo pipefail

revdiff_bin=$(command -v revdiff) || {
  echo "rd: revdiff is not on PATH" >&2
  exit 1
}

tmp=$(mktemp -d "${TMPDIR:-/tmp}/rd-XXXXXX")
trap 'rm -rf "$tmp"' EXIT

# The overlay closes as soon as revdiff exits, so its stderr and exit code go
# to files; rc is written last, so its presence means revdiff is done.
# The overlay starts from the terminal server's environment, not this shell's,
# so env carries the variables revdiff needs.
# shellcheck disable=SC2016
cmd=(sh -c 'dir=$1; shift; "$@" 2>"$dir/err"; echo "$?" >"$dir/rc.tmp"; mv "$dir/rc.tmp" "$dir/rc"' sh "$tmp" env)
for name in EDITOR VISUAL REVDIFF_HISTORY_DIR; do
  if [[ -n ${!name:-} ]]; then
    cmd+=("$name=${!name}")
  fi
done
cmd+=("$revdiff_bin" "--output=$tmp/out" "$@")

if [[ -n ${TMUX:-} ]]; then
  # tmux expands -T and -d as formats, so each "#" is doubled.
  dir_name=${PWD##*/}
  tmux display-popup -E -w 90% -h 90% -T " rd: ${dir_name//#/##} " -d "${PWD//#/##}" \
    -- "${cmd[@]}"
elif [[ -n ${WEZTERM_PANE:-} ]] && command -v wezterm >/dev/null; then
  pane=$(wezterm cli split-pane --bottom --percent 90 --pane-id "$WEZTERM_PANE" --cwd "$PWD" \
    -- "${cmd[@]}")
  # Closing the split by hand skips the rc file, so every 2s the wait also
  # checks that the pane still exists.
  tick=0
  until [[ -f $tmp/rc ]]; do
    if ((tick++ % 7 == 0)) &&
      ! wezterm cli list --format json | jq -e --argjson p "$pane" 'any(.[]; .pane_id == $p)' >/dev/null; then
      break
    fi
    sleep 0.3
  done
else
  echo "rd: needs tmux or WezTerm" >&2
  exit 1
fi

rc=$(cat "$tmp/rc" 2>/dev/null || echo 1)
if ((rc != 0)); then
  cat "$tmp/err" >&2 2>/dev/null || echo "rd: revdiff closed without finishing" >&2
  exit "$rc"
fi
if [[ -s $tmp/out ]]; then
  cat "$tmp/out"
else
  echo "No annotations."
fi
