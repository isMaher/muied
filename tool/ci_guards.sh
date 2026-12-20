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

exit $status
