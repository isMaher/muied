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

# 2. lib/core and lib/ui must not import lib/features (layering, M-56).
layer_hits=$(grep -rnE "^(import|export) ['\"](package:mouid/features/|(\.\./)+features/)" lib/core lib/ui || true)
if [ -n "$layer_hits" ]; then
  echo "::error::lib/core or lib/ui imports lib/features:"
  echo "$layer_hits"
  status=1
else
  echo "OK: lib/core and lib/ui have no lib/features imports"
fi

# 3. Strings live in lib/l10n/*.arb (M-54). Hand-written *_strings.dart
# classes are not allowed.
strings_files=$(git ls-files -- 'lib/**/*_strings.dart')
if [ -n "$strings_files" ]; then
  echo "::error::*_strings.dart files found. Move their text into lib/l10n/app_en.arb and app_ar.arb (M-54):"
  echo "$strings_files"
  status=1
else
  echo "OK: no *_strings.dart files"
fi

exit $status
