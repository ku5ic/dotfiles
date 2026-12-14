#!/usr/bin/env bats
# Tests for ~/.dotfiles/scripts/asdf_prune.sh.
#
# A stub asdf earlier on PATH answers `plugin list` from $PLUGINS, answers
# `list <tool>` from $LISTINGS/<tool> (asdf's own format, `*` marking the
# current version), and logs every `uninstall` call, so no test touches the
# real asdf.
#
# Run with: bats tests/

setup() {
  SCRIPT="$BATS_TEST_DIRNAME/../scripts/asdf_prune.sh"
  export TOOL_VERSIONS_FILE="$BATS_TEST_TMPDIR/.tool-versions"
  export LISTINGS="$BATS_TEST_TMPDIR/listings"
  export UNINSTALL_LOG="$BATS_TEST_TMPDIR/uninstall.log"
  export PLUGINS=foo
  STUB_BIN="$BATS_TEST_TMPDIR/bin"

  mkdir -p "$STUB_BIN" "$LISTINGS"
  : >"$TOOL_VERSIONS_FILE"
  : >"$UNINSTALL_LOG"
  cat >"$STUB_BIN/asdf" <<'EOF'
#!/usr/bin/env bash
case "$1 $2" in
"plugin list") printf '%s\n' $PLUGINS ;;
list\ *) cat "$LISTINGS/$2" ;;
uninstall\ *) echo "$2 $3" >>"$UNINSTALL_LOG" ;;
esac
EOF
  chmod +x "$STUB_BIN/asdf"
}

prune() {
  PATH="$STUB_BIN:$PATH" run "$SCRIPT" "$@"
}

installed() {
  local tool="$1"
  shift
  printf '  %s\n' "$@" >"$LISTINGS/$tool"
}

@test "dry run prints the stale versions and uninstalls nothing" {
  installed foo 1.0.0 2.0.0

  prune

  [ "$status" -eq 0 ]
  [[ "$output" == *"would uninstall foo 1.0.0"* ]]
  [[ "$output" != *"foo 2.0.0"* ]]
  [ ! -s "$UNINSTALL_LOG" ]
}

@test "--apply keeps the newest versions by version order, not text order" {
  installed foo 4.0.10 4.0.3 4.0.7

  prune --apply --keep 2

  [ "$status" -eq 0 ]
  [ "$(cat "$UNINSTALL_LOG")" = "foo 4.0.3" ]
}

@test "--apply keeps a pinned version and the current one" {
  printf '%s\n' '  1.0.0' ' *2.0.0' '  3.0.0' '  4.0.0' >"$LISTINGS/foo"
  echo "foo 1.0.0" >"$TOOL_VERSIONS_FILE"

  prune --apply

  [ "$status" -eq 0 ]
  [ "$(cat "$UNINSTALL_LOG")" = "foo 3.0.0" ]
}

@test "--by major keeps the newest version of each of the newest major lines" {
  installed foo 24.18.0 24.19.0 26.14.0 26.15.0 22.1.0

  prune --apply --by major --keep 2

  [ "$status" -eq 0 ]
  [ "$(cat "$UNINSTALL_LOG")" = "foo 26.14.0
foo 24.18.0
foo 22.1.0" ]
}

@test "--by minor keeps the newest version of each of the newest minor lines" {
  installed foo 3.14.4 3.14.7 3.15.2 3.15.3 3.13.9

  prune --apply --by minor --keep 2

  [ "$status" -eq 0 ]
  [ "$(cat "$UNINSTALL_LOG")" = "foo 3.15.2
foo 3.14.4
foo 3.13.9" ]
}

@test "--keep 0 uninstalls everything but the current version" {
  printf '%s\n' '  1.0.0' ' *2.0.0' '  3.0.0' >"$LISTINGS/foo"

  prune --apply --keep 0

  [ "$status" -eq 0 ]
  [ "$(cat "$UNINSTALL_LOG")" = "foo 3.0.0
foo 1.0.0" ]
}

@test "--by with an unknown level exits 2" {
  prune --by year

  [ "$status" -eq 2 ]
  [[ "$output" == *"--by needs major, minor, or patch"* ]]
}

@test "named tools limit the prune to those tools" {
  export PLUGINS="foo bar"
  installed foo 1.0.0 2.0.0
  installed bar 1.0.0 2.0.0

  prune --apply bar

  [ "$status" -eq 0 ]
  [ "$(cat "$UNINSTALL_LOG")" = "bar 1.0.0" ]
}

@test "--keep without a number exits 2" {
  prune --keep two

  [ "$status" -eq 2 ]
  [[ "$output" == *"--keep needs a number"* ]]
}
