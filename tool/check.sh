#!/usr/bin/env bash
# Local replacement for .github/workflows/ci.yml. Run from anywhere in the repo.
#
#   tool/check.sh          full run: pub get, build_runner check, gen-l10n,
#                          analyze, guards, format (warning), tests + coverage
#   tool/check.sh --quick  analyze, guards and the tests of changed areas
#                          (used by the pre-push hook, see tool/install-hooks.sh)
#
# Env: CHECK_BASE=<ref> sets what --quick diffs against
#      (default: the upstream branch, else origin/main).
#      CHECK_STALL_SECS=<n> kills stuck test processes after n quiet seconds
#      (default 180).
set -uo pipefail

cd "$(git rev-parse --show-toplevel)" || exit 1

mode=full
case "${1:-}" in
  --quick) mode=quick ;;
  "" | --full) ;;
  -h | --help) sed -n '2,13p' "$0"; exit 0 ;;
  *) echo "Unknown option: $1 (use --quick or --full)"; exit 2 ;;
esac

# Toolchain: Xcode shim (Xcode license not accepted on this machine), then FVM.
shim=/private/tmp/claude-501/s/483104524135/scratchpad/shim
[ -d "$shim" ] && PATH="$shim:$PATH"
if [ -f .fvmrc ] && command -v jq >/dev/null 2>&1; then
  fvm_bin="$HOME/fvm/versions/$(jq -r .flutter .fvmrc)/bin"
  [ -x "$fvm_bin/flutter" ] && PATH="$fvm_bin:$PATH"
fi
export PATH

run() { nice -n 20 "$@"; }

# flutter test with a hang breaker. On this machine a flutter_tester process
# sometimes stays alive after its tests finish, and `flutter test` then waits
# forever (--timeout cannot catch it). If the output stops for
# CHECK_STALL_SECS (default 180), kill this repo's testers so the run goes on;
# the affected file is then reported as failed.
run_tests() {
  local out stall=${CHECK_STALL_SECS:-180} pid last=-1 size quiet=0 status
  out=$(mktemp -t muied-test)
  run flutter test --timeout 60s "$@" >"$out" 2>&1 &
  pid=$!
  tail -f "$out" &
  local tailer=$!
  while kill -0 "$pid" 2>/dev/null; do
    sleep 10
    size=$(wc -c <"$out")
    if [ "$size" = "$last" ]; then quiet=$((quiet + 10)); else quiet=0; last=$size; fi
    if [ "$quiet" -ge "$stall" ]; then
      echo "check.sh: no test output for ${stall}s, killing stuck flutter_tester processes"
      pkill -f "flutter_tester.*--packages=$PWD/" || true
      quiet=0
    fi
  done
  wait "$pid"; status=$?
  sleep 1; { kill "$tailer"; wait "$tailer"; } 2>/dev/null
  # flutter test can exit 0 after a tester was killed; trust the summary too.
  if grep -qE 'Some tests failed|\[E\]$' "$out"; then status=1; fi
  rm -f "$out"
  return $status
}
step() { printf '\n== %s\n' "$*"; }
fail() { printf '\nFAILED: %s\n' "$*"; exit 1; }

echo "flutter: $(command -v flutter)"

if [ "$mode" = full ]; then
  step "pub get"
  run flutter pub get || fail "flutter pub get"

  step "build_runner (generated files must be committed and current)"
  # Only generated files count, so edits made during the run do not trip it.
  gen_state() {
    git status --porcelain --untracked-files=all -- \
      '*.g.dart' '*.freezed.dart' '*.mocks.dart' '*.gr.dart' '*.config.dart'
    git --no-pager diff -- '*.g.dart' '*.freezed.dart' '*.mocks.dart' '*.gr.dart' '*.config.dart' | shasum
  }
  before=$(gen_state)
  run dart run build_runner build -d || fail "build_runner"
  after=$(gen_state)
  if [ "$before" != "$after" ]; then
    git status --porcelain -- '*.g.dart' '*.freezed.dart' '*.mocks.dart' '*.gr.dart' '*.config.dart'
    fail "build_runner changed generated files. Commit the regenerated files."
  fi

  step "gen-l10n"
  run flutter gen-l10n || fail "flutter gen-l10n"
fi

step "dart analyze"
run dart analyze || fail "dart analyze"

step "guards"
bash tool/ci_guards.sh || fail "tool/ci_guards.sh"

if [ "$mode" = full ]; then
  step "format (warning only)"
  if ! run dart format --output=none --set-exit-if-changed lib test >/dev/null; then
    n=$(dart format --output=none lib test 2>/dev/null | grep -c '^Changed')
    echo "WARNING: $n files need dart format (non-blocking, M-32)"
  else
    echo "OK: formatted"
  fi

  step "flutter test --coverage"
  run_tests --coverage || fail "flutter test"
  if [ -f coverage/lcov.info ]; then
    awk -F: '/^LF:/{f+=$2} /^LH:/{h+=$2}
      END{ if (f) printf "Coverage: %.1f%% (%d of %d lines)\n", 100*h/f, h, f }' \
      coverage/lcov.info
  fi
  printf '\nAll checks passed.\n'
  exit 0
fi

# --quick: map changed files to test paths.
base=${CHECK_BASE:-}
if [ -z "$base" ]; then
  base=$(git rev-parse --abbrev-ref --symbolic-full-name '@{u}' 2>/dev/null || echo origin/main)
fi
changed=$( { git diff --name-only "$(git merge-base HEAD "$base")" HEAD; git diff --name-only HEAD; } | sort -u)

targets=()
add() { [ -e "$1" ] && targets+=("$1"); }
while IFS= read -r f; do
  case "$f" in
    test/*_test.dart) add "$f" ;;
    lib/features/*) add "test/features/$(echo "$f" | cut -d/ -f3)" ;;
    lib/core/*) add "test/core/$(echo "$f" | cut -d/ -f3)" ;;
    lib/app/* | lib/main.dart | lib/l10n/*) add test/app ;;
    lib/ui/*) add test/ui ;;
    pubspec.yaml | pubspec.lock) add test ;;
  esac
done <<<"$changed"

if [ ${#targets[@]} -eq 0 ]; then
  echo "No changed areas with tests (base: $base). Skipping tests."
  exit 0
fi
# A whole-suite target makes the rest redundant.
for t in "${targets[@]}"; do [ "$t" = test ] && targets=(test) && break; done
# Dedupe (bash 3.2 on macOS has no mapfile).
uniq_targets=$(printf '%s\n' "${targets[@]}" | sort -u)
targets=()
while IFS= read -r t; do targets+=("$t"); done <<<"$uniq_targets"

step "flutter test ${targets[*]} (changed since $base)"
run_tests "${targets[@]}" || fail "flutter test"
printf '\nQuick checks passed.\n'
