#!/bin/bash
# usage: setup-server-mise.sh <ssh-host-alias>
#
# Run it on the local machine, for an alias from ~/.ssh/config that logs in as root. It
#   1. installs the local ssh key on the server (ssh-copy-id asks for the password once),
#   2. starts the srp reverse proxy, the server reaches the internet through it,
#   3. uploads itself and runs the server part below over ssh.
# Everything up to `mise install` runs unattended; the GitHub key step at the end prompts.
set -euo pipefail

server_part() {
    local proxy=http://127.0.0.1:$1
    export DEBIAN_FRONTEND=noninteractive

    cd
    # update and upgrade
    apt update && apt upgrade -y

    # basic software
    apt -y --no-upgrade install tree stow less rsync netcat-openbsd git curl

    # proxy: the reverse tunnel opened by srp may still be coming up
    export http_proxy=$proxy https_proxy=$proxy
    local tries=0
    until curl -fsS --max-time 5 -o /dev/null https://github.com; do
        ((++tries < 30)) || { echo "proxy $proxy is not reachable: is the srp tunnel up?" >&2; return 1; }
        sleep 1
    done

    # config files
    [[ -d dotfiles ]] || git clone https://github.com/morethan987/arch-dotfiles.git dotfiles
    mkdir -p backup
    mv -n .bashrc .profile backup/ 2>/dev/null || true
    mkdir -p ~/.config ~/.local/bin ~/.local/share
    (cd dotfiles && ./stow.sh gpu-server)

    # git config
    git config --global user.email "2404385626@qq.com"
    git config --global user.name "morethan987"

    # install mise. It lands in ~/.local/bin, which only ~/.profile adds to PATH, and only
    # at login: this session started before the directory existed, so add it here as well
    export PATH="$HOME/.local/bin:$PATH"
    curl -fsSL https://mise.run | sh

    # install all; GitHub is slow through the tunnel, the default timeout is 30s
    MISE_HTTP_TIMEOUT=600 mise install

    # github ssh
    # gh auth login

    # or generate ssh key by yourself
    mkdir -p ~/.ssh
    chmod 700 ~/.ssh
    ssh-keygen -t rsa -b 4096 -C "2404385626@qq.com" -f ~/.ssh/github -N ""
    eval "$(ssh-agent -s)"
    ssh-add ~/.ssh/github
    cat >> ~/.ssh/config <<'EOF'
Host github.com
    HostName github.com
    User git
    IdentityFile ~/.ssh/github
EOF
    cat ~/.ssh/github.pub

    echo -e "\033[31m"
    echo "============================================================"
    echo "  [ MANUAL ACTION REQUIRED ]"
    echo "  Copy the public key above and add it to GitHub:"
    echo "  https://github.com/settings/ssh/new"
    echo "  Title: any name you like"
    echo "  Key: paste the entire ssh-rsa ... line shown above"
    echo "  After uploading, press Enter to continue."
    echo "============================================================"
    echo -e "\033[0m"

    read -r -p "Press Enter after uploading the key to GitHub..." || true

    # exits 1 even when authenticated
    ssh -T git@github.com || true

    # fix /etc/environment not loaded
    # usually caused by docker container
    echo "set -a; [ -f /etc/environment ] && . /etc/environment; set +a" > /etc/profile.d/load_env.sh
}

local_part() {
    local host=$1 port
    local remote=/tmp/setup-server-mise.sh

    # 1. key login
    if ! ssh -o BatchMode=yes -o ConnectTimeout=10 -o StrictHostKeyChecking=accept-new "$host" true 2>/dev/null; then
        ssh-copy-id -o StrictHostKeyChecking=accept-new "$host"
        ssh -o BatchMode=yes "$host" true 2>/dev/null \
            || { echo "key login to $host still fails after ssh-copy-id" >&2; return 1; }
    fi

    # 2. reverse proxy (srp refuses to start an alias that is already running)
    if ! srp status "$host" 2>/dev/null | grep -q '"Status":"running"'; then
        srp start "$host"
    fi
    port=$(srp status "$host" | sed -n 's/.*"RemotePort":\([0-9]\+\).*/\1/p')
    [[ $port =~ [1-9] ]] || { echo "srp: no remote port for $host" >&2; return 1; }
    echo "reverse proxy on $host: 127.0.0.1:$port"

    # 3. run the server part there, with a terminal for the prompts at the end
    ssh "$host" "cat > $remote" < "$0"
    ssh -t "$host" "bash $remote --remote $port"
}

case "${1:-}" in
    --remote) server_part "${2:?}" ;;    # internal: run on the server by local_part
    -h|--help|'') echo "usage: $(basename "$0") <ssh-host-alias>   (root on an Ubuntu GPU server)" >&2; exit 1 ;;
    *) local_part "$1" ;;
esac
