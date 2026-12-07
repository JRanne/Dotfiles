#!/usr/bin/env bash
# Symlink the configs in this repository into ~/.config.
# Works wherever the repository is cloned; an existing config that is not
# already a symlink is moved aside to <name>.bak.<timestamp>, never deleted.
set -euo pipefail

DOTFILES_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CONFIG_DIR="${XDG_CONFIG_HOME:-$HOME/.config}"

# List of configurations to mirror
CONFIGS=("kitty" "nvim" "starship" "zellij")

mkdir -p "$CONFIG_DIR"

echo "Linking dotfiles from $DOTFILES_DIR into $CONFIG_DIR..."

for config in "${CONFIGS[@]}"; do
  SOURCE="$DOTFILES_DIR/$config"
  TARGET="$CONFIG_DIR/$config"

  if [ ! -e "$SOURCE" ]; then
    echo "Warning: $SOURCE does not exist, skipping..."
    continue
  fi

  if [ -L "$TARGET" ]; then
    if [ "$(readlink "$TARGET")" = "$SOURCE" ]; then
      echo "$config: already linked"
      continue
    fi
    # A symlink holds no data of its own, so replacing it loses nothing.
    rm "$TARGET"
  elif [ -e "$TARGET" ]; then
    BACKUP="$TARGET.bak.$(date +%Y%m%d%H%M%S)"
    echo "$config: moving existing $TARGET to $BACKUP"
    mv "$TARGET" "$BACKUP"
  fi

  ln -s "$SOURCE" "$TARGET"
  echo "$config: linked"
done

echo "Done."
