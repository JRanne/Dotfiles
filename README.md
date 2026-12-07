# Dotfiles

Personal configs, linked into `~/.config` by the NixOS flake
([nixos-config](https://github.com/JRanne/nixos-config), `modules/dotfiles.nix`):

| Folder | Linked to |
| --- | --- |
| `nvim/` | `~/.config/nvim` (lazy.nvim; Mason binaries run through nix-ld) |
| `zellij/` | `~/.config/zellij` |
| `starship/starship.toml` | not linked: the flake sets a Vimma-coloured prompt |

Terminal, bar, launcher and theme live in the NixOS flake, not here.
