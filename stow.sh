#!/bin/bash
# usage: ./stow.sh <laptop|headlessarch|gpu-server>
# One machine = one profile: pkgs are the packages to stow, enable lists the user units to enable on this machine.
# (Every unit file in the systemd package gets linked; units that are not enabled are inert and never started.)
set -euo pipefail
cd "$(dirname "$(readlink -f "$0")")"

case ${1:?usage: stow.sh <laptop|headlessarch|gpu-server>} in
  laptop)
    pkgs=(airpipe alacritty clish fuzzel gammastep gh git helix mise moxide navi niri pueue
          scripts srp swayidle swaylock systemd vim vpn waybar xdg-desktop-portal
          xdg-desktop-portal-termfilechooser yazi zathura zed zk zsh host-laptop)
    enable=(airpipe.service);;      # mping.timer stays disabled on the laptop (unit files kept)
  headlessarch)
    pkgs=(zsh clish helix mise pueue scripts srp systemd vpn host-headlessarch)
    enable=(cauth.service pueued.service);;
  gpu-server)
    pkgs=(bash vim helix)
    enable=();;
  *) echo "unknown profile: $1" >&2; exit 1;;
esac

stow -R "${pkgs[@]}"
if ((${#enable[@]})); then
  systemctl --user daemon-reload
  systemctl --user enable "${enable[@]}"
fi
