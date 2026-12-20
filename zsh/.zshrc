# Plain zsh, no framework.

# Add ~/.local/bin to PATH
typeset -U path
path=("$HOME/.local/bin" $path)

# History
HISTFILE=~/.zsh_history
HISTSIZE=50000
SAVEHIST=50000
setopt share_history hist_ignore_all_dups hist_ignore_space

setopt auto_cd interactive_comments
bindkey -e

# Up/Down search history for what you have already typed
autoload -Uz up-line-or-beginning-search down-line-or-beginning-search
zle -N up-line-or-beginning-search
zle -N down-line-or-beginning-search
bindkey '^[[A' up-line-or-beginning-search
bindkey '^[[B' down-line-or-beginning-search
bindkey '^[OA' up-line-or-beginning-search
bindkey '^[OB' down-line-or-beginning-search
bindkey '^[[H' beginning-of-line
bindkey '^[[F' end-of-line
bindkey '^[[3~' delete-char

# Completion: menu selection, case-insensitive
autoload -Uz compinit && compinit
zstyle ':completion:*' menu select
zstyle ':completion:*' matcher-list 'm:{a-z}={A-Z}'

# Powerline prompt in solid colours: folder, git branch, status.
autoload -Uz vcs_info add-zsh-hook
zstyle ':vcs_info:git:*' formats '%b'
add-zsh-hook precmd vcs_info
setopt prompt_subst

# Rounded and arrow shapes need a symbols font; without one, use plain blocks.
if [[ -n $(fc-list ':charset=e0b0 e0b4 e0b6' family 2>/dev/null) ]]; then
    PL_LEFT='' PL_SEP=$'\ue0b0' PL_RIGHT=$'\ue0b0'
else
    PL_LEFT='' PL_SEP='' PL_RIGHT=''
fi

powerline_prompt() {
    # Dark segments with coloured text, like the Waybar pills.
    local last=$? end='#313244'
    print -n "%K{$end}%F{#89b4fa}%B %~ %b"
    if [[ -n $vcs_info_msg_0_ ]]; then
        print -n "%K{#45475a}%F{$end}$PL_SEP%F{#cba6f7} ${vcs_info_msg_0_//\%/%%} "
        end='#45475a'
    fi
    if (( last )); then
        print -n "%K{#f38ba8}%F{$end}$PL_SEP%F{#11111b} $last "
        end='#f38ba8'
    fi
    print -n "%k%F{$end}$PL_RIGHT%f"
}
PROMPT='$(powerline_prompt) '

alias ls='ls --color=auto'
alias ll='ls -lah'
alias grep='grep --color=auto'

# Plugins from pacman. Syntax highlighting has to be loaded last.
for plugin in zsh-autosuggestions zsh-syntax-highlighting; do
    file=/usr/share/zsh/plugins/$plugin/$plugin.zsh
    [[ -r $file ]] && source $file
done
unset plugin file
