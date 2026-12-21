#!/usr/bin/env bash
# Installs an optional git pre-push hook that runs `tool/check.sh --quick`.
# Skip it once with `git push --no-verify`. Remove it with
# `tool/install-hooks.sh --uninstall`.
set -euo pipefail

cd "$(git rev-parse --show-toplevel)"
hooks_dir=$(git rev-parse --git-path hooks)
hook="$hooks_dir/pre-push"
marker="# muied: tool/check.sh --quick"

if [ "${1:-}" = "--uninstall" ]; then
  if [ -f "$hook" ] && grep -qF "$marker" "$hook"; then
    rm "$hook"
    echo "Removed $hook"
  else
    echo "No Muied pre-push hook installed."
  fi
  exit 0
fi

if [ -f "$hook" ] && ! grep -qF "$marker" "$hook"; then
  echo "A different pre-push hook exists at $hook. Not replacing it."
  exit 1
fi

mkdir -p "$hooks_dir"
cat >"$hook" <<EOF
#!/usr/bin/env bash
$marker
exec "\$(git rev-parse --show-toplevel)/tool/check.sh" --quick
EOF
chmod +x "$hook"
echo "Installed $hook"
