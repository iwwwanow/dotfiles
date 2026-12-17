export ZSH="$HOME/.oh-my-zsh"
export GPG_TTY=$(tty)

# persistent ssh-agent (systemd user unit, socket-activated, shared across all shells).
# A forwarded agent (ssh -A) and a live session agent are kept; a socket file left behind by a
# dead agent is not — ssh would hang on it (gcr-ssh-agent after a restart). Plain ssh sessions
# on the desktop get no SSH_AUTH_SOCK otherwise.
# Socket name: Arch — ssh-agent.socket, Ubuntu — openssh_agent; gcr as the last resort.
# ssh-add -l exit: 0 — keys listed, 1 — agent alive but empty, 2 — cannot connect
_ssh_agent_ok() {
    [ -S "$1" ] || return 1
    SSH_AUTH_SOCK="$1" ssh-add -l >/dev/null 2>&1
    (( $? != 2 ))
}

if ! _ssh_agent_ok "${SSH_AUTH_SOCK:-}"; then
    unset SSH_AUTH_SOCK
    for _sock in "$XDG_RUNTIME_DIR/ssh-agent.socket" "$XDG_RUNTIME_DIR/openssh_agent" "$XDG_RUNTIME_DIR/gcr/ssh"; do
        if _ssh_agent_ok "$_sock"; then
            export SSH_AUTH_SOCK="$_sock"
            break
        fi
    done
    unset _sock
fi
unfunction _ssh_agent_ok

# ZSH_THEME must be empty when using an external prompt (Pure)
ZSH_THEME=""

plugins=(git zsh-autosuggestions zsh-syntax-highlighting)

[ -f "$ZSH/oh-my-zsh.sh" ] && source "$ZSH/oh-my-zsh.sh"

# bat — цветами терминала (ANSI-палитра ghostty = тема uiu), а не своей темой
export BAT_THEME=ansi

# $EDITOR/$VISUAL для CLI-инструментов. yazi, запущенный из sway, шелл не читает —
# у него свой fallback на nvim в ~/.config/yazi/yazi.toml.
export EDITOR=nvim
export VISUAL=nvim

# PATH
export PATH=$HOME/.local/bin:$PATH
export PATH="$HOME/.meteor:$PATH"
export PATH=$PATH:$HOME/Applications/zls/zig-out/bin
export PATH="$HOME/.cargo/bin:$PATH"

# nvm
export NVM_DIR="$HOME/.nvm"
[ -s "$NVM_DIR/nvm.sh" ] && \. "$NVM_DIR/nvm.sh"
[ -s "$NVM_DIR/bash_completion" ] && \. "$NVM_DIR/bash_completion"

# bun
export BUN_INSTALL="$HOME/.bun"
export PATH="$BUN_INSTALL/bin:$PATH"
[ -s "$HOME/.bun/_bun" ] && source "$HOME/.bun/_bun"

# pnpm
export PNPM_HOME="$HOME/.local/share/pnpm"
case ":$PATH:" in
  *":$PNPM_HOME:"*) ;;
  *) export PATH="$PNPM_HOME:$PATH" ;;
esac

# jetbrains
___MY_VMOPTIONS_SHELL_FILE="${HOME}/.jetbrains.vmoptions.sh"
[ -f "${___MY_VMOPTIONS_SHELL_FILE}" ] && source "${___MY_VMOPTIONS_SHELL_FILE}"

# aliases
alias alert='notify-send --urgency=low -i "$([ $? = 0 ] && echo terminal || echo error)" "$(history|tail -n1|sed -e '\''s/^\s*[0-9]\+\s*//;s/[;&|]\s*alert$//'\'')"'
alias projects="cd ~/Projects"
alias scripts="cd ~/Scripts"
alias n.="nvim ."
alias lzd='lazydocker'
alias lzg='lazygit'
alias gb='git -c pager.branch=false branch --sort=-committerdate --format="%(color:yellow)%(refname:short)%(color:reset) %(contents:subject) %(color:green)(%(committerdate:relative))%(color:reset)"'
alias zj='zellij attach --create main'
alias zzz='systemctl suspend'
# codex copies to the native clipboard, and via OSC 52 too only when it sees SSH_TTY/SSH_CONNECTION.
# Inside zellij a pane inherits the *server's* env: a session started on the desktop itself has
# WAYLAND_DISPLAY and no SSH_*, so after `ssh desktop` + attach the copy lands in the desktop
# clipboard, not the laptop's. Forcing SSH_TTY makes codex always send OSC 52 as well — that goes
# to whichever terminal is attached (laptop over ssh, desktop locally). See the diary in the private repo.
codex() { SSH_TTY="${SSH_TTY:-$TTY}" command codex "$@" }
# Auto-forwards the desktop's dev ports (docker publishes on any bind + loopback
# dev servers like a shifted `bun`), so browsing http://localhost:PORT from here
# always matches dev-server origin checks. Ports already on 0.0.0.0 are reachable
# over Tailscale (http://desktop:PORT) too. The port list is computed by
# ~/.local/bin/desktop-dev-ports; desktop-watch polls it in the background for
# the session's lifetime, forwarding anything started *after* connecting.
# The remote env is for a zellij server created over ssh (e.g. after the desktop reboots):
# it inherits the ssh tty env, so panes lack WAYLAND_DISPLAY/DISPLAY and GUI clipboard
# reads in codex/opencode fail. Exporting the desktop's graphical session vars keeps the
# clipboard reachable. An already running server keeps its old env until restarted.
desktop() {
	local fwd=(-L 4200:localhost:4200)
	local ports
	ports=$(desktop-dev-ports 2>/dev/null)
	local p
	for p in ${(f)ports}; do
		fwd+=(-L "${p}:localhost:${p}")
	done

	local watch_pid
	{
		desktop-watch &
		watch_pid=$!
		ssh "${fwd[@]}" desktop -t '
			export WAYLAND_DISPLAY="${WAYLAND_DISPLAY:-wayland-0}"
			export DISPLAY="${DISPLAY:-:0}"
			export XDG_RUNTIME_DIR="${XDG_RUNTIME_DIR:-/run/user/1000}"
			export DBUS_SESSION_BUS_ADDRESS="${DBUS_SESSION_BUS_ADDRESS:-unix:path=/run/user/1000/bus}"
			if [[ -z "${XAUTHORITY:-}" ]]; then
				for f in "$XDG_RUNTIME_DIR"/.mutter-Xwaylandauth.*; do
					[[ -e "$f" ]] && export XAUTHORITY="$f" && break
				done
			fi
			zellij attach --create main 2>/dev/null || zellij
		'
	} always {
		kill "$watch_pid" 2>/dev/null
	}
}

# Add a forward for one extra port to an already-open `desktop` session (via ControlMaster),
# without reconnecting or restarting zellij. Usage: desktop-fwd 3002
desktop-fwd() {
	ssh -O forward -L "${1}:localhost:${1}" desktop
}

# prompt (Pure)
fpath+=($HOME/.zsh/pure)
autoload -U promptinit; promptinit
prompt pure

# local overrides (not tracked in git)
[ -f ~/.zshrc.local ] && source ~/.zshrc.local

# TODO: move to opt
if [ -d "$HOME/adb-fastboot/platform-tools" ] ; then
 export PATH="$HOME/adb-fastboot/platform-tools:$PATH"
fi


# bun completions
[ -s "$HOME/.bun/_bun" ] && source "$HOME/.bun/_bun"

# The next line updates PATH for CLI.
if [ -f "$HOME/yandex-cloud/path.bash.inc" ]; then source "$HOME/yandex-cloud/path.bash.inc"; fi

# The next line enables shell command completion for yc.
if [ -f "$HOME/yandex-cloud/completion.zsh.inc" ]; then source "$HOME/yandex-cloud/completion.zsh.inc"; fi


# opencode: Ansible ставит версию в /usr/local/bin (роль workstation), она должна выигрывать;
# каталог установщика opencode.ai/v2/install — только запасной, поэтому в конце PATH
export PATH="$PATH:$HOME/.opencode/bin"

