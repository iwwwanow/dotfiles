# dotfiles

Personal configs for Arch Linux: zsh, neovim, zellij, sway, waybar and friends.
Managed with [GNU Stow](https://www.gnu.org/software/stow/), split by machine role:

- `core/` — shell, nvim, zellij, CLI tools (any machine)
- `gui/` — sway, waybar, tofi, dunst, terminals, fonts (graphical machines)

Machine-specific bits (SSH config, git identity, agent settings, bootstrap, docs)
live in a separate private repository.

## Install

```bash
git clone git@github.com:iwwwanow/dotfiles.git ~/Projects/iwwwanow_dotfiles
cd ~/Projects/iwwwanow_dotfiles
stow -R -v -t ~ core gui   # desktop
stow -R -v -t ~ core       # headless
```

Make zsh the default shell once:

```bash
chsh -s "$(which zsh)"
```
