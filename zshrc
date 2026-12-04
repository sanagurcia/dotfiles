# ~/.zshrc on this Mac; sourced as ~/.zshrc.local on Coder.

typeset -U path
path=(/opt/homebrew/bin $HOME/.local/bin /opt/homebrew/opt/libpq/bin $path $HOME/go/bin)

# Appended, not prepended: brew's git ships a wrapper around git's *bash*
# completion, which shadows zsh's own far richer _git. _git is the only overlap.
fpath=($fpath /opt/homebrew/share/zsh/site-functions)
autoload -Uz compinit && compinit

# Arrow through the candidates instead of typing more of the name, and stop
# caring about case or - vs _ while doing it.
zstyle ':completion:*' menu select
zstyle ':completion:*' matcher-list 'm:{a-z-}={A-Za-z_}'

# I check out local branches, not one of 2k remote ones or 2k tags. _git only
# defines _git-checkout if nobody else has, so defining it here wins. Its own
# helper is no good either: that one also offers HEAD, FETCH_HEAD and ORIG_HEAD.
_git_local_branches() {
  compadd -- ${(f)"$(git for-each-ref --format='%(refname:short)' refs/heads 2>/dev/null)"}
}
_git-checkout() {
  _arguments '-b[create and check out a new branch]:new branch:' \
             '*:local branch:_git_local_branches'
}

# History is how I get long commands back (Ctrl-R, !!, !$), so keep plenty of it
# and write it as I go — detached tmux sessions get killed and never exit cleanly.
HISTFILE=$HOME/.zsh_history
HISTSIZE=50000
SAVEHIST=50000
setopt hist_ignore_all_dups hist_reduce_blanks hist_verify inc_append_history

# Prompt: host:cwd:branch / ❯
# Hex on the Mac, not named colours: those are palette indices, and iTerm2's
# palette is not one I want here. Hex ignores the background too, so two sets:
# saturated and dark enough to read on white, lighter tints of the same hues on
# dark, picked by the macOS appearance.
#
# On Coder the palette is the right tool. T3 Code's terminal swaps its sixteen
# colours with the Mac's appearance, so an index follows it live, with nothing
# to ask the terminal at shell start (see bin/_bg for why not). 12 and 13 are
# the bright blue and magenta, which only differ from the plain ones on dark;
# bright green is too pale on white, so that one is plain.
if [[ $OSTYPE != darwin* ]]; then
  _pb=12 _pg=2 _pm=13
elif [[ $(defaults read -g AppleInterfaceStyle 2>/dev/null) != Dark ]]; then
  _pb='#0051f3' _pg='#007400' _pm='#af00af'
else
  _pb='#6fa8ff' _pg='#7ed37e' _pm='#d98fd9'
fi
autoload -Uz vcs_info
zstyle ':vcs_info:git:*' formats '%b'
precmd_functions+=(vcs_info)
setopt prompt_subst
PROMPT="%F{$_pb}%m%f:%F{$_pg}%~%f:%F{$_pm}\${vcs_info_msg_0_}%f
%F{$_pb}  ❯%f "
unset _pb _pg _pm
RPROMPT=''   # the Coder image starts starship, which leaves one on the right

export RIPGREP_CONFIG_PATH="$HOME/.ripgreprc"
export AUTARC="postgresql://postgres@127.0.0.1:54322/postgres"
export CLICOLOR=1

# bat's auto:system follows the macOS light/dark setting and keeps working in an
# fzf preview, where stdout is redirected and terminal detection cannot run. It
# is macOS-only and warns into the preview pane anywhere else, so off the Mac
# pick dark outright — as _dpick does for delta.
if [[ $OSTYPE == darwin* ]]; then
  export BAT_THEME=auto:system
else
  export BAT_THEME=dark
fi

# Put the default alias's node on PATH without sourcing nvm's 4.8k lines (210ms);
# nvm itself loads on first use, so `nvm use` still works. Mac only — the Coder
# image has no nvm and brings its own node.
if [ -r $HOME/.nvm/alias/default ]; then
  export NVM_DIR="$HOME/.nvm"
  path=($NVM_DIR/versions/node/v$(<$NVM_DIR/alias/default)*/bin(N[-1]) $path)
  nvm() { unfunction nvm; . /opt/homebrew/opt/nvm/nvm.sh; nvm "$@"; }
fi

alias ll='ls -l' la='ls -a'
# Always land in a tmux session on the coder box, so I don't forget to start one.
# `ssh-coder <cmd>` still runs a one-off command; `-n <name>` picks another session.
ssh-coder() {
  local host=main.heiliger-space.santiago.coder session=coder
  [[ $1 == -n ]] && { session=$2; shift 2; }
  (( $# )) && { ssh "$host" "$@"; return; }
  ssh -t "$host" "tmux new-session -A -D -s ${(q)session}"
}

# Claude Code takes its width from the tty, and 145 columns is a punishing line
# length to read prose at. Narrow the tty rather than the window: the emulator
# never finds out, so every other pane and workflow keeps the full width. Put it
# back on the way out, and stay out of the way when the output is a pipe.
claude() {
  [[ -t 1 ]] || { command claude "$@"; return; }
  local cols=$(tput cols) ret
  (( cols > 90 )) && stty cols 90
  command claude "$@"
  ret=$?
  (( cols > 90 )) && stty cols $cols
  return $ret
}

# Ghost-text the rest of a command from history; right arrow accepts it. The
# grey is tuned for a light terminal — lower is darker. The style applies either
# way; the Coder image sources its own copy before this file, so only Homebrew's
# needs loading here.
ZSH_AUTOSUGGEST_HIGHLIGHT_STYLE='fg=245'
_as=/opt/homebrew/share/zsh-autosuggestions/zsh-autosuggestions.zsh
[ -r $_as ] && source $_as
unset _as

# Ctrl-R fuzzy-searches the whole history, Ctrl-T drops a file path into the
# line I am typing, Alt-C cds into a directory I pick.
eval "$(fzf --zsh)"

command -v wt >/dev/null && eval "$(wt config shell init zsh)"   # after compinit
