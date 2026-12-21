#!/bin/bash

## run srp before running this

cd
# update and upgrade
apt update && apt upgrade

# basic software
apt -y --no-upgrade install tree stow less rsync netcat-openbsd

# proxy
export http_proxy=http://127.0.0.1:7890
export https_proxy=http://127.0.0.1:7890
# export http_proxy=http://127.0.0.1:51847
# export https_proxy=http://127.0.0.1:51847

# config files
git clone --branch headless https://github.com/morethan987/arch-dotfiles.git dotfiles
mkdir backup
mv .bashrc .profile backup/ 2>/dev/null || true
mkdir -p ~/.config ~/.local/bin ~/.local/share
cd dotfiles
stow bash vim helix
cd && source .bashrc

# git config
git config --global user.email "2404385626@qq.com"
git config --global user.name "morethan987"

# install mise
curl -fsSL https://mise.run | sh
cd && source .bashrc

# install uv and LSPs
mise use -g uv@latest
mise use -g ty@latest
mise use -g ruff@latest

# install just
mise use -g just@latest

# install helix
mise use -g helix@latest
hx --version

# github cli
mise use -g gh@latest
gh --version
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

read -r -p "Press Enter after uploading the key to GitHub..."

ssh -T git@github.com

cd
# install pueue
curl -fsSL https://github.com/Nukesor/pueue/releases/latest/download/pueue-x86_64-unknown-linux-musl -o .local/bin/pueue
chmod +x .local/bin/pueue
curl -fsSL https://github.com/Nukesor/pueue/releases/latest/download/pueued-x86_64-unknown-linux-musl -o .local/bin/pueued
chmod +x .local/bin/pueued

# install zoxide, fzf
mise use -g zoxide@latest
mise use -g fzf@latest

# restic, backup tool
mise use -g restic@latest

mise use herdr@latest
mise use -g oh-my-pi@latest

# fix /etc/environment not loaded
# usually caused by docker container
sudo sh -c 'echo "set -a; [ -f /etc/environment ] && . /etc/environment; set +a" > /etc/profile.d/load_env.sh'
