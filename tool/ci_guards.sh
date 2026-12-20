#!/usr/bin/env bash
# Cheap grep checks run by CI. Run from the repo root: bash tool/ci_guards.sh
set -uo pipefail

status=0

# 1. Private reference material must never be committed.
ref_files=$(git ls-files -- '.ref' '.ref/*' '**/.ref/*')
if [ -n "$ref_files" ]; then
  echo "::error::.ref/ files are tracked by git. Remove them with git rm --cached:"
  echo "$ref_files"
  status=1
else
  echo "OK: no .ref/ files tracked"
fi

# 2. lib/core must not import lib/features (layering, roadmap M-56).
# TODO(M-56): existing violations make this a warning. Set CORE_FEATURES_STRICT=1
# by default once lib/core/db/providers.dart and
# lib/core/notifications/notification_service.dart no longer import features.
core_hits=$(grep -rnE "^import ['\"](package:mouid/features/|(\.\./)+features/)" lib/core || true)
if [ -n "$core_hits" ]; then
  if [ "${CORE_FEATURES_STRICT:-0}" = "1" ]; then
    echo "::error::lib/core imports lib/features:"
    status=1
  else
    echo "::warning::lib/core imports lib/features (warning only until M-56):"
  fi
  echo "$core_hits"
else
  echo "OK: lib/core has no lib/features imports"
fi

# 3. Hand-written *_strings.dart classes are moving to the ARB files (M-54).
# Warning only until the last one is gone.
strings_files=$(git ls-files -- 'lib/**/*_strings.dart')
strings_count=$(printf '%s' "$strings_files" | grep -c . || true)
if [ "$strings_count" -gt 0 ]; then
  echo "::warning::$strings_count *_strings.dart files left to move into lib/l10n/*.arb (M-54):"
  echo "$strings_files"
else
  echo "OK: no *_strings.dart files left"
fi

exit $status
