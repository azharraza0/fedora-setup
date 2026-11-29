# ~/.zshrc — plain zsh, no plugins, no frameworks
# ---------------------------------------------------------------


# ---------- Shell options ----------
setopt AUTO_CD               # type a dir name to cd into it
setopt AUTO_PUSHD PUSHD_IGNORE_DUPS PUSHD_SILENT
setopt INTERACTIVE_COMMENTS  # allow # comments in the shell
setopt PROMPT_SUBST          # expand $(...) inside PROMPT
setopt NO_BEEP
setopt CORRECT               # suggest fixes for mistyped commands

# ---------- History ----------
HISTFILE=~/.zsh_history
HISTSIZE=50000
SAVEHIST=50000
setopt EXTENDED_HISTORY      # store timestamps
setopt SHARE_HISTORY         # share history across terminals
setopt HIST_IGNORE_DUPS HIST_IGNORE_ALL_DUPS
setopt HIST_IGNORE_SPACE     # prefix a command with a space to hide it
setopt HIST_REDUCE_BLANKS
setopt HIST_VERIFY           # show !! expansions before running

# ---------- Colors for ls / completion ----------
if [[ $OSTYPE == darwin* ]]; then
  export CLICOLOR=1
  alias ls='ls -G'
else
  alias ls='ls --color=auto'
fi
# Fallback LS_COLORS (macOS doesn't set one) so completion menus are colored
if [[ -z $LS_COLORS ]]; then
  export LS_COLORS='di=1;34:ln=36:so=35:pi=33:ex=32:bd=34;46:cd=34;43:su=30;41:sg=30;46:tw=30;42:ow=30;43'
fi

alias grep='grep --color=auto'
alias diff='diff --color=auto'
alias ll='ls -lAh'
alias la='ls -A'
alias ..='cd ..'
alias ...='cd ../..'

# Colored man pages
export LESS_TERMCAP_mb=$'\e[1;31m'
export LESS_TERMCAP_md=$'\e[1;36m'
export LESS_TERMCAP_me=$'\e[0m'
export LESS_TERMCAP_so=$'\e[1;33;44m'
export LESS_TERMCAP_se=$'\e[0m'
export LESS_TERMCAP_us=$'\e[1;32m'
export LESS_TERMCAP_ue=$'\e[0m'

# ---------- Completion ----------
autoload -Uz compinit && compinit -d "${XDG_CACHE_HOME:-$HOME/.cache}/zcompdump"
zstyle ':completion:*' menu select
zstyle ':completion:*' matcher-list 'm:{a-z}={A-Z}' 'r:|[._-]=* r:|=*'
zstyle ':completion:*' list-colors ${(s.:.)LS_COLORS}
zstyle ':completion:*' group-name ''
zstyle ':completion:*:descriptions' format '%F{yellow}── %d ──%f'
zstyle ':completion:*:warnings'     format '%F{red}no matches%f'
zstyle ':completion:*' special-dirs true
bindkey '^[[Z' reverse-menu-complete   # Shift-Tab goes backwards

# ---------- Key bindings ----------
bindkey -e   # emacs style (Ctrl-A, Ctrl-E, Ctrl-R...)

# Up/Down: search history by what you've already typed
autoload -Uz up-line-or-beginning-search down-line-or-beginning-search
zle -N up-line-or-beginning-search
zle -N down-line-or-beginning-search
bindkey '^[[A' up-line-or-beginning-search
bindkey '^[[B' down-line-or-beginning-search
bindkey '^[OA' up-line-or-beginning-search
bindkey '^[OB' down-line-or-beginning-search

# Word jumping + Home/End/Delete
bindkey '^[[1;5C' forward-word      # Ctrl-Right
bindkey '^[[1;5D' backward-word     # Ctrl-Left
bindkey '^[[1;3C' forward-word      # Alt-Right
bindkey '^[[1;3D' backward-word     # Alt-Left
bindkey '^[[H'  beginning-of-line
bindkey '^[[F'  end-of-line
bindkey '^[[3~' delete-char

# ---------- Git prompt (one git call, no plugins) ----------
# Output looks like:  on  main ⇡1⇣2 +3 !2 ?1
#   +staged  !unstaged  ?untracked  ⇡ahead  ⇣behind
GIT_ICON=$'\ue702'

git_prompt_info() {
  command git rev-parse --is-inside-work-tree &>/dev/null || return

  local branch="" ab line
  local -i ahead=0 behind=0 staged=0 unstaged=0 untracked=0

  while IFS= read -r line; do
    case $line in
      '# branch.head '*) branch=${line#'# branch.head '} ;;
      '# branch.ab '*)
        ab=${line#'# branch.ab '}
        ahead=${${ab%% *}#+}
        behind=${ab##* -}
        ;;
      '1 '*|'2 '*)
        [[ ${line[3]} != . ]] && (( staged++ ))
        [[ ${line[4]} != . ]] && (( unstaged++ ))
        ;;
      'u '*) (( unstaged++ )) ;;
      '? '*) (( untracked++ )) ;;
    esac
  done < <(command git status --porcelain=v2 --branch 2>/dev/null)

  [[ $branch == '(detached)' ]] && branch=":$(command git rev-parse --short HEAD 2>/dev/null)"

  local out=" %F{8}on%f %F{208}${GIT_ICON}%f %F{magenta}${branch}%f"
  (( ahead     )) && out+=" %F{cyan}⇡${ahead}%f"
  (( behind    )) && out+="%F{cyan}⇣${behind}%f"
  (( staged    )) && out+=" %F{green}+${staged}%f"
  (( unstaged  )) && out+=" %F{yellow}!${unstaged}%f"
  (( untracked )) && out+=" %F{red}?${untracked}%f"
  print -rn -- "$out"
}

# ---------- Command timer (shown on the right) ----------
zmodload zsh/datetime
autoload -Uz add-zsh-hook

_cmd_start_hook() { _cmd_start=$EPOCHREALTIME }
_cmd_end_hook() {
  RPROMPT=''
  if [[ -n $_cmd_start ]]; then
    local -i secs=$(( EPOCHREALTIME - _cmd_start ))
    unset _cmd_start
    if (( secs >= 2 )); then
      local t
      (( secs >= 3600 )) && t+="$(( secs / 3600 ))h"
      (( secs >= 60 ))   && t+="$(( secs % 3600 / 60 ))m"
      t+="$(( secs % 60 ))s"
      RPROMPT="%F{8}took ${t}%f"
    fi
  fi
}
add-zsh-hook preexec _cmd_start_hook
add-zsh-hook precmd  _cmd_end_hook

# ---------- Prompt ----------
# user@host only shows over SSH or as root
_prompt_who() {
  if [[ -n $SSH_CONNECTION || $EUID -eq 0 ]]; then
    print -rn -- '%F{yellow}%n@%m%f '
  fi
}

# Line 1: [user@host] ~/path on  branch +1 !2 ?3
# Line 2: ❯  (green = last command OK, red = failed, shows exit code)
PROMPT='$(_prompt_who)%F{blue}%B%~%b%f$(git_prompt_info)'$'\n''%(?.%F{green}❯%f.%F{red}❯ [%?]%f) '
PROMPT2='%F{8}…%f '

# ---------- Git aliases ----------
alias g='git'
alias gs='git status -sb'
alias ga='git add'
alias gaa='git add --all'
alias gc='git commit'
alias gcm='git commit -m'
alias gca='git commit --amend'
alias gco='git checkout'
alias gsw='git switch'
alias gb='git branch'
alias gd='git diff'
alias gds='git diff --staged'
alias gl='git log --graph --pretty=format:"%C(yellow)%h%C(reset) %C(green)(%ar)%C(reset) %s %C(blue)<%an>%C(reset)%C(auto)%d%C(reset)" -20'
alias gp='git push'
alias gpl='git pull --rebase'
alias gf='git fetch --all --prune'

# ---------- Misc ----------
export EDITOR=${EDITOR:-vim}
export PATH="$HOME/.local/bin:$PATH"

# Make a dir and cd into it
mkcd() { mkdir -p -- "$1" && cd -- "$1"; }

# ---------- Autosuggestions + syntax highlighting ----------
source /usr/share/zsh-autosuggestions/zsh-autosuggestions.zsh
source /usr/share/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh
