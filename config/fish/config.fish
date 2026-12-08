# >>> lig pre >>>
eval ('/opt/homebrew/opt/lig/bin/lig' init fish pre | string collect)
# <<< lig pre <<<
# Interactive Fish configuration managed by Ansible.
# Keep machine-specific credentials and overrides in ~/.config/fish/local.fish.

if test -r "$HOME/.config/fish/local.fish"
    source "$HOME/.config/fish/local.fish"
end

# Keep Homebrew and user-installed tools available in every Fish session.
fish_add_path --prepend /opt/homebrew/bin /opt/homebrew/opt/openssh/bin /opt/homebrew/opt/ruby/bin \
    "$HOME/.config/scripts" "$HOME/.local/bin" "$HOME/go/bin" "$HOME/.cargo/bin" \
    "$HOME/.composer/vendor/bin" /usr/local/bin

set -U fish_prompt_pwd_dir_length 0
set -gx XDG_CONFIG_HOME "$HOME/.config"
set -gx XDG_DATA_HOME "$HOME/.local/share"
set -gx XDG_STATE_HOME "$HOME/.local/state"
set -gx XDG_CACHE_HOME "$HOME/.cache"
set -gx EDITOR /opt/homebrew/bin/nvim
set -gx VISUAL /opt/homebrew/bin/nvim
set -gx MANPAGER '/opt/homebrew/bin/nvim +Man!'
set -gx GOBIN "$HOME/go/bin"
set -gx LUA_PATH 'lua/?.lua;lua/?/init.lua;;'

# Use Fish's native vi-style command-line editing.
fish_vi_key_bindings

# In vi normal mode, `yy` copies the command line to the system clipboard.
bind --mode default yy fish_clipboard_copy

# Shared tool integrations. Each command is optional so a partial install remains usable.
if type -q fzf
    fzf --fish | source
end
if type -q atuin
    atuin init fish | source
    # In vi normal mode, use `k` for Atuin history search. Insert-mode `k` is unchanged.
    bind --mode default k _atuin_search
end
if type -q zoxide
    zoxide init fish | source
end
if type -q mise
    mise activate fish | source
end

alias pname 'herdr pane rename "$HERDR_PANE_ID" "$PWD"'
alias reload 'exec fish -l'
alias ld lazydocker
alias dcdn 'docker compose down'
alias dcupd 'docker compose up -d'
alias lg lazygit
alias cls clear
alias cl clear
alias .. 'cd ..'
alias ... 'cd ../..'
alias .... 'cd ../../..'
alias ..... 'cd ../../../..'
alias cd z
alias dl 'cd ~/Downloads'
alias h history
alias ls 'eza --icons --color=always --group-directories-first'
alias ll 'eza -alF --icons --color=always --group-directories-first'
alias la 'eza -a --icons --color=always --group-directories-first'
alias l 'eza -F --icons --color=always --group-directories-first'
alias cpwd "pwd | tr -d '\n' | pbcopy"
alias cat bat
alias how tldr
alias pcopy pbcopy
alias ppaste pbpaste
alias v 'nvim .'
alias vi 'nvim .'
alias vim nvim
alias g git
alias gs 'git status'
alias gd 'git diff'
alias ga 'git add'
alias gc 'git commit'
alias gcm 'git commit -m'
alias gpush 'git push'
alias gpull 'git pull'
alias lg lazygit
alias b 'but tui'
alias scan 'nmap -Pn -F -sV'
alias dig doggo

function refresh-neovim --description "Remove Neovim plugins, cache, and state"
    read -P "Remove all installed Neovim plugins and state? [y/N] " answer
    if not string match -qi "y" -- $answer
        echo "Cancelled."
        return 0
    end

    rm -rf -- "$HOME/.local/share/nvim/lazy" "$HOME/.local/share/nvim/site" \
        "$HOME/.local/state/nvim" "$HOME/.cache/nvim"
    echo "Neovim plugins, cache, and state removed."
end

function cpath
    if not test -e "$argv[1]"
        echo 'usage: cpath <file-or-directory>' >&2
        return 1
    end
    string join '' (realpath "$argv[1]") | pbcopy
end

function groot
    set -l root (git rev-parse --show-toplevel 2>/dev/null)
    and cd "$root"
end

function y
    set -l tmp (mktemp -t yazi-cwd.XXXXXX)
    yazi $argv --cwd-file="$tmp"
    if test -r "$tmp"
        set -l cwd (string collect < "$tmp")
        if test -n "$cwd"; and test "$cwd" != "$PWD"
            cd "$cwd"
        end
    end
    rm -f -- "$tmp"
end

function but-apply-open-prs --description "Select and apply open GitHub PR branches with GitButler"
    if not type -q gh
        echo "but-apply-open-prs: gh is not installed" >&2
        return 127
    end

    if not type -q but
        echo "but-apply-open-prs: but is not installed" >&2
        return 127
    end

    # `type -q` checks whether the command exists without printing anything.
    if not type -q fzf
        echo "but-apply-open-prs: fzf is not installed" >&2
        return 127
    end

    set -l prs (gh pr list --state open --json number,headRefName,title --jq '.[] | [.number, .headRefName, .title] | @tsv')
    if test (count $prs) -eq 0
        echo "No open PRs found."
        return 0
    end

    # Pipe PRs into fzf; `--multi` enables Tab to mark multiple PRs, then Enter confirms them.
    # `--accept-nth=2` returns only the selected PR branch names for `but apply`.
    set -l selected_branches (printf "%s\n" $prs | fzf --multi --prompt="Apply PRs> " --delimiter="\t" --with-nth="1,3,2" --accept-nth=2 --preview='gh pr view {1} --comments')
    if test $status -ne 0; or test (count $selected_branches) -eq 0
        echo "No PRs selected."
        return 0
    end

    for branch in $selected_branches
        if test -z "$branch"
            echo "but-apply-open-prs: selected PR did not include a branch name" >&2
            return 1
        end

        echo "Applying $branch"
        but apply "$branch"; or return $status
    end
end

function camc-search --description "Search camcloud repos for a value"
    grep -R \
        --include='*.php' --include='*.js' --include='*.html' \
        --exclude-dir=vendor --exclude-dir=node_modules \
        -- $argv ~/camcloud/repos/ | fzf --delimiter ':' \
        --preview 'bat --color=always --highlight-line {2} {1}'
end

function y
	set tmp (mktemp -t "yazi-cwd.XXXXXX")
	command yazi $argv --cwd-file="$tmp"
	if read -z cwd < "$tmp"; and [ "$cwd" != "$PWD" ]; and test -d "$cwd"
		builtin cd -- "$cwd"
	end
	command rm -f -- "$tmp"
end

function stagingIp
    nslookup lb-web-x-staging-application-2122346514.us-east-1.elb.amazonaws.com |
        awk '/^Address:/ { ip = $2 } END { print ip }' |
        pbcopy
end

function joomla44Ip
    nslookup lb-web-x-dev-application-44-937135642.us-east-1.elb.amazonaws.com |
        awk '/^Address:/ { ip = $2 } END { print ip }' |
        pbcopy
end

function apache-dev
    aws ec2 describe-instances \
        --filters 'Name=tag:Name,Values=dev-apache' \
        --query 'Reservations[].Instances[].{ID:InstanceId,PrivateIP:PrivateIpAddress,PublicIP:PublicIpAddress}' \
        --output table
end

function web-staging
    aws ec2 describe-instances \
        --filters 'Name=tag:Name,Values=web-staging' \
        --query 'Reservations[].Instances[].{ID:InstanceId,PrivateIP:PrivateIpAddress,PublicIP:PublicIpAddress}' \
        --output table
end

function web-x
    aws ec2 describe-instances \
        --filters 'Name=tag:Name,Values=web-x' \
        --query 'Reservations[].Instances[].{ID:InstanceId,PrivateIP:PrivateIpAddress,PublicIP:PublicIpAddress}' \
        --output table
end

function sql --description 'Pick and open a saved vi-sql connection'
    for tool in vi-sql fzf
        if not type -q $tool
            echo "sql: $tool is not installed" >&2
            return 127
        end
    end

    set -l connections (vi-sql --connection-list); or return $status
    set -l names
    set -l width 0
    for line in $connections
        if test $width -eq 0
            # The header has a 3-character prefix; data rows have a 2-character prefix.
            set -l heading (string match -rg '^( +NAME +)URL *$' -- "$line")
            if test -n "$heading"
                set width (math (string length -- "$heading") - 3)
            end
            continue
        end
        test -n "$line"; or break  # The table ends before the current-connection legend.
        string match -rq '^[ *] ' -- "$line"; or continue
        string match -rq '^ +---- +--- *$' -- "$line"; and continue
        set -l name (string sub --start 3 --length $width -- "$line" | string trim --right)
        test -n "$name"; and set -a names "$name"
    end

    if not set -q names[1]
        echo 'sql: no saved vi-sql connections found' >&2
        return 1
    end

    set -l name (printf '%s\n' $names | env FZF_DEFAULT_OPTS= FZF_DEFAULT_OPTS_FILE= fzf --prompt='vi-sql > ')
    switch $status
        case 0
            test -n "$name"; or return 0
            vi-sql --connection-name="$name"
        case 1 130
            return 0  # No match or cancelled.
        case '*'
            echo 'sql: could not open the connection picker' >&2
            return 1
    end
end

# Added by OrbStack: command-line tools and integration
# This won't be added again if you remove it.
source ~/.orbstack/shell/init2.fish 2>/dev/null || :
# >>> lig post >>>
eval ('/opt/homebrew/opt/lig/bin/lig' init fish post | string collect)
# <<< lig post <<<
