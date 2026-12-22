# Dotfiles

A folder for my Arch dotfiles.

## Requirements

Ensure the following is installed.

### Git

```shell
# for Arch Linux
sudo pacman -S git

# for Ubuntu
sudo apt update && sudo apt install git
```

### Stow

```shell
# for Arch Linux
sudo pacman -S stow

# for Ubuntu
sudo apt update && sudo apt install stow
```

## How to use

Check out the dotfiles in $HOME directory using git.

> Before run the following cmd, ensure you are in the root directory of dotfiles. 

```shell
# via ssh if you need to push modification back to remote repo
# note that you should config the .ssh before run the cmd
git clone git@github.com:morethan987/arch-dotfiles.git dotfiles

# or via http if you just use the dotfiles
git clone https://github.com/morethan987/arch-dotfiles.git dotfiles

cd dotfiles
```

Use GNU stow to create symlinks for specific software.

```shell
# create zsh dotfiles
stow zsh

# create several dotfiles
stow zsh helix opencode
```

If get something wrong, simply undo it.

```shell
stow -D zsh
```

## Multiple machines

There is only one branch (`main`). A machine is not a branch; it is a profile in `./stow.sh`:

| profile        | machine                         | enabled user units                | overlay package     |
|----------------|---------------------------------|-----------------------------------|---------------------|
| `laptop`       | Arch laptop with GUI            | `airpipe.service`                 | `host-laptop`       |
| `headlessarch` | Arch headless box               | `cauth.service`, `pueued.service` | `host-headlessarch` |
| `gpu-server`   | Ubuntu GPU server (root, bash)  | –                                 | `host-gpu-server`   |

The packages each profile stows are listed in `stow.sh`. On every machine:

```shell
git pull && ./stow.sh <profile>
```

Rules:

1. A machine's differences live in exactly two places: its line in `stow.sh` and its `host-<profile>/` package. Never in a branch.
2. Only files that must differ per machine go into `host-<profile>/` (currently the mise tool set, the zsh prompt colour and the proxy port). Everything else is selected by which packages a profile stows.
   `host-laptop`/`host-headlessarch` add tools through `~/.config/mise/conf.d/`; `host-gpu-server` carries a complete `config.toml` instead, because that server shares no tools with the others and does not stow `mise`.
   `mise use -g` writes through the symlink into the repo file (the common one, or the gpu-server overlay), so commit what it changes.
3. `bash` and `zsh` both own `~/.aliases` and `~/.functions/`, so a machine can stow only one of them.
4. All systemd user units live in the `systemd` package and get linked everywhere it is stowed; only the units in a profile's `enable` list are enabled. `.wants/` links are not tracked.
5. Runtime files (`*.pid`, `*.wants/`, helix `runtime`) are gitignored. Do not `git clean -fdx` the repo: it deletes the `.wants/` links (re-running `./stow.sh` restores them).
6. `host-<profile>/.config/host/profile` is a mutual-exclusion marker: stowing two overlay packages on one machine is refused by stow.

Unused packages, stowed nowhere: `clipcat` `environment.d` `ghostty` `mako` `noctalia` `opencode` `surfingkeys` `swww`.

A host package may also ship `.config/host/bash` / `.config/host/zsh`: they are sourced by `.bashrc` / `.zshrc` after the common settings (e.g. `PROXY_SERVER`, which `prx` uses).

To add a machine class: create `host-<name>/` with a `profile` marker and add a line to `stow.sh`.
