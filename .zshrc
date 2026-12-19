# THEME (OH MY ZSH)
export ZSH="$HOME/.oh-my-zsh"
plugins=(git)
# fzf: Ctrl+R searches the history, Ctrl+T the files. fzf-tab: Tab opens a searchable menu
# (cloned into ~/.oh-my-zsh/custom/plugins, see README.md). Skipped where missing.
(( $+commands[fzf] )) && plugins+=(fzf)
(( $+commands[fzf] )) && [ -d "$ZSH/custom/plugins/fzf-tab" ] && plugins+=(fzf-tab)
ZSH_THEME="theme"  # ~/.config/themes/zsh/theme.zsh-theme (follows the global theme)
source $ZSH/oh-my-zsh.sh
if (( $+functions[fzf-tab-complete] )); then
    zstyle ':completion:*:*:*:*:*' menu no          # fzf-tab draws the menu
    zstyle ':completion:*:descriptions' format '[%d]'
    zstyle ':fzf-tab:*' use-fzf-default-opts yes     # theme colors
fi

# LS_COLORS and completion colors: set by the theme (~/.config/themes/current/zsh.zsh)
alias ls='ls --color=auto'

[ -f "$HOME/.local/bin/env" ] && . "$HOME/.local/bin/env"  # uv

# ALIASES 
alias c="clear"
alias wifi="nmtui"
[[ $HOST == T490 ]] && export LIBVA_DRIVER_NAME=iHD  # Intel VA-API, laptop only
export XDG_STATE_HOME="$HOME/.local/state"

# User binaries (uv tools, cargo install), when the directories exist
typeset -U path
path=("$HOME/.local/bin"(N/) "$HOME/.cargo/bin"(N/) $path)

# Suggestions and syntax highlighting: Arch/CachyOS packages, skipped where missing.
# Highlighting must be loaded last.
for f in zsh-autosuggestions zsh-syntax-highlighting; do
    f=/usr/share/zsh/plugins/$f/$f.zsh
    [ -f "$f" ] && source "$f"
done
unset f
