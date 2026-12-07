#!/usr/bin/env bash
# Start the Neovim config headless and fail if it reports an error.
#
#   scripts/nvim-smoke.sh            test with the plugins already installed
#   scripts/nvim-smoke.sh --restore  first install plugins at the commits in
#                                    lazy-lock.json (fresh machine, CI)
set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
# Load the config from this checkout, wherever ~/.config/nvim points.
export XDG_CONFIG_HOME="$REPO_DIR"

WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT

if [[ "${1:-}" == "--restore" ]]; then
    echo "==> Installing plugins from lazy-lock.json"
    nvim --headless "+Lazy! restore" +qa
    echo
fi

printf 'local x = 1\nreturn x\n' > "$WORK/sample.lua"
printf '# Title\n\nSome *text*.\n' > "$WORK/sample.md"

echo "==> Starting Neovim"
nvim --headless "$WORK/sample.lua" "$WORK/sample.md" \
    "+lua vim.wait(3000)" \
    "+bnext" \
    "+lua vim.wait(1000)" \
    "+redir! > $WORK/messages.txt | silent messages | redir END" \
    +qa > "$WORK/output.txt" 2>&1 || {
        echo "Neovim exited with an error:"
        cat "$WORK/output.txt"
        exit 1
    }

cat "$WORK/output.txt" "$WORK/messages.txt" > "$WORK/all.txt"
if grep -nE 'E[0-9]{2,4}:|Error|stack traceback|Failed to' "$WORK/all.txt"; then
    echo
    echo "FAILED: Neovim reported the errors above."
    exit 1
fi
echo "No errors on startup."
echo

echo "==> :checkhealth config (informational)"
nvim --headless "+checkhealth config" "+silent write! $WORK/health.txt" +qa > /dev/null 2>&1 || true
cat "$WORK/health.txt" 2>/dev/null || echo "(no health report)"
