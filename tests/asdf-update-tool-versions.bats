#!/usr/bin/env bats
# Tests for ~/.dotfiles/scripts/asdf_update_tool_versions.sh.
#
# A stub asdf earlier on PATH answers `latest` from $LATEST, answers `where`
# from the versions listed in $INSTALLED, and logs every `install` call, so no
# test touches the network or the real asdf.
#
# Run with: bats tests/

setup() {
  SCRIPT="$BATS_TEST_DIRNAME/../scripts/asdf_update_tool_versions.sh"
  TOOL_VERSIONS="$BATS_TEST_TMPDIR/.tool-versions"
  export INSTALLED="$BATS_TEST_TMPDIR/installed"
  export INSTALL_LOG="$BATS_TEST_TMPDIR/install.log"
  export CALL_LOG="$BATS_TEST_TMPDIR/calls.log"
  export LATEST=2.0.0
  STUB_BIN="$BATS_TEST_TMPDIR/bin"

  mkdir -p "$STUB_BIN"
  : >"$INSTALLED"
  : >"$INSTALL_LOG"
  cat >"$STUB_BIN/asdf" <<'EOF'
#!/usr/bin/env bash
echo "$*" >>"$CALL_LOG"
case "$1" in
latest) echo "$LATEST" ;;
where) grep -qx "$2 $3" "$INSTALLED" ;;
install) echo "$2 $3" >>"$INSTALL_LOG" ;;
esac
EOF
  chmod +x "$STUB_BIN/asdf"
}

run_install() {
  PATH="$STUB_BIN:$PATH" run "$SCRIPT" --install "$TOOL_VERSIONS"
}

@test "updates every asdf plugin before resolving versions" {
  echo "foo 2.0.0" >"$TOOL_VERSIONS"

  PATH="$STUB_BIN:$PATH" run "$SCRIPT" "$TOOL_VERSIONS"

  [ "$status" -eq 0 ]
  [ "$(head -n1 "$CALL_LOG")" = "plugin update --all" ]
}

@test "--install installs a missing up-to-date pin" {
  echo "foo 2.0.0" >"$TOOL_VERSIONS"

  run_install

  [ "$status" -eq 0 ]
  [ "$(cat "$INSTALL_LOG")" = "foo 2.0.0" ]
}

@test "--install skips an up-to-date pin that is already installed" {
  echo "foo 2.0.0" >"$TOOL_VERSIONS"
  echo "foo 2.0.0" >"$INSTALLED"

  run_install

  [ "$status" -eq 0 ]
  [ ! -s "$INSTALL_LOG" ]
}

@test "--install installs the new version of an outdated pin and repins it" {
  echo "foo 1.0.0" >"$TOOL_VERSIONS"
  echo "foo 1.0.0" >"$INSTALLED"

  run_install

  [ "$status" -eq 0 ]
  [ "$(cat "$INSTALL_LOG")" = "foo 2.0.0" ]
  [ "$(cat "$TOOL_VERSIONS")" = "foo 2.0.0" ]
}

@test "--install updates a symlink's target and keeps the symlink" {
  local target="$BATS_TEST_TMPDIR/tool-versions"
  echo "foo 1.0.0" >"$target"
  ln -s "$target" "$TOOL_VERSIONS"

  run_install

  [ "$status" -eq 0 ]
  [ -L "$TOOL_VERSIONS" ]
  [ "$(cat "$target")" = "foo 2.0.0" ]
}
