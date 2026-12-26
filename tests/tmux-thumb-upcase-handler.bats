#!/usr/bin/env bats
# Tests for ~/.dotfiles/scripts/tmux_thumb_upcase_handler.sh.
#
# The script hardcodes /usr/bin/open, so TMUX_THUMB_DRY_RUN=1 makes it print
# the launch target instead. Every test runs from a scratch cwd with no tmux
# pane, so file resolution only ever sees files the test creates.
#
# Run with: bats tests/

setup() {
  SCRIPT="$BATS_TEST_DIRNAME/../scripts/tmux_thumb_upcase_handler.sh"
  cd "$BATS_TEST_TMPDIR"
}

handle() {
  TMUX_THUMB_DRY_RUN=1 TMUX= "$SCRIPT" "$@"
}

@test "scheme-less host with a path opens as https" {
  run handle 'github.com/foo/bar'
  [ "$status" -eq 0 ]
  [ "$output" = 'https://github.com/foo/bar' ]
}

@test "bare dotted host opens as https" {
  run handle 'www.example.com'
  [ "$status" -eq 0 ]
  [ "$output" = 'https://www.example.com' ]
}

@test "port, query and fragment survive the https prefix" {
  run handle 'example.com:8080/a?b=1#c'
  [ "$status" -eq 0 ]
  [ "$output" = 'https://example.com:8080/a?b=1#c' ]
}

@test "trailing prose punctuation is stripped before the https prefix" {
  run handle '(github.com/x/y).'
  [ "$status" -eq 0 ]
  [ "$output" = 'https://github.com/x/y' ]
}

@test "an existing file beats the domain reading of the same string" {
  touch 'example.com'
  run handle 'example.com'
  [ "$status" -eq 0 ]
  [ "$output" = 'example.com' ]
}

@test "a relative path with no dotted host is left alone" {
  run handle 'src/foo.ts'
  [ "$status" -eq 0 ]
  [ "$output" = 'src/foo.ts' ]
}

@test "an explicit scheme is passed through untouched" {
  run handle 'https://a.com/b'
  [ "$status" -eq 0 ]
  [ "$output" = 'https://a.com/b' ]
}

@test "a path with spaces opens whole" {
  mkdir 'My Notes'
  touch 'My Notes/a plan.md'
  run handle "$PWD/My Notes/a plan.md"
  [ "$status" -eq 0 ]
  [ "$output" = "$PWD/My Notes/a plan.md" ]
}

@test "words after a path with spaces are dropped until it exists" {
  mkdir 'My Notes'
  touch 'My Notes/plan.md'
  run handle "$PWD/My Notes/plan.md, then read other.md"
  [ "$status" -eq 0 ]
  [ "$output" = "$PWD/My Notes/plan.md" ]
}

@test "a line number after a path with spaces is dropped to open it" {
  mkdir 'My Notes'
  touch 'My Notes/plan.md'
  run handle "$PWD/My Notes/plan.md:12"
  [ "$status" -eq 0 ]
  [ "$output" = "$PWD/My Notes/plan.md" ]
}

@test "a path with spaces that isn't on disk ends at its first space" {
  run handle '/no such/plan.md'
  [ "$status" -eq 0 ]
  [ "$output" = '/no' ]
}

@test "--print copies a path with spaces and drops the words after it" {
  mkdir 'My Notes'
  touch 'My Notes/plan.md'
  run handle --print "$PWD/My Notes/plan.md and other.md"
  [ "$status" -eq 0 ]
  [ "$output" = "$PWD/My Notes/plan.md" ]
}

@test "--print keeps the ~ of a path with spaces" {
  mkdir 'My Notes'
  touch 'My Notes/plan.md'
  HOME="$PWD" run handle --print '~/My Notes/plan.md and other.md'
  [ "$status" -eq 0 ]
  [ "$output" = '~/My Notes/plan.md' ]
}

@test "text with spaces that isn't a path is copied whole" {
  run handle --print 'two words'
  [ "$status" -eq 0 ]
  [ "$output" = 'two words' ]
}

@test "--print still copies the trimmed target without launching" {
  run handle --print '(github.com/x/y).'
  [ "$status" -eq 0 ]
  [ "$output" = 'github.com/x/y' ]
}
