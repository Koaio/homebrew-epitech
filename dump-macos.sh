#!/usr/bin/env bash
#
# Équivalent macOS du dump.sh d'Epitech (https://github.com/Epitech/dump).
#
#   curl -fsSL https://raw.githubusercontent.com/Koaio/homebrew-epitech/master/dump-macos.sh | bash
#
# Variables optionnelles :
#   EPITECH_TAP=koaio/epitech     tap Homebrew à utiliser
#   EPITECH_DOCKER=orbstack       runtime Docker pour banana : orbstack | docker | colima | none
#   EPITECH_NO_TEAMS=1            ne pas installer Microsoft Teams

set -euo pipefail

TAP="${EPITECH_TAP:-koaio/epitech}"
DOCKER_RUNTIME="${EPITECH_DOCKER:-orbstack}"

clear 2>/dev/null || true
echo "INSTALLING TOOLS AND PACKAGES FOR EPITECH'S DUMP (macOS)"

die() { echo "Erreur : $*" 1>&2; exit 1; }

if [[ "$(uname -s)" != "Darwin" ]]; then
    die "Ce script est pour macOS. Sur Ubuntu 26.04, utilise le dump.sh officiel."
fi

# Contrairement au dump Ubuntu, il ne faut PAS être root : Homebrew refuse.
if [[ $EUID -eq 0 ]]; then
    die "Lance ce script sans sudo (Homebrew refuse de tourner en root)."
fi

# Équivalent de build-essential : les Command Line Tools d'Xcode (clang, make, git).
if ! xcode-select -p >/dev/null 2>&1; then
    echo "Installation des Command Line Tools d'Xcode (une fenêtre va s'ouvrir)..."
    xcode-select --install || true
    until xcode-select -p >/dev/null 2>&1; do sleep 10; done
fi

# Équivalent d'apt : Homebrew.
if ! command -v brew >/dev/null 2>&1; then
    for b in /opt/homebrew/bin/brew /usr/local/bin/brew; do
        [[ -x "$b" ]] && eval "$("$b" shellenv)" && break
    done
fi
if ! command -v brew >/dev/null 2>&1; then
    echo "Installation de Homebrew..."
    /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)" </dev/null
    for b in /opt/homebrew/bin/brew /usr/local/bin/brew; do
        [[ -x "$b" ]] && eval "$("$b" shellenv)" && break
    done
fi
command -v brew >/dev/null 2>&1 || die "Homebrew introuvable après installation."

BREW_PREFIX="$(brew --prefix)"
SHELLENV_LINE="eval \"\$($BREW_PREFIX/bin/brew shellenv)\""
grep -qsF "$SHELLENV_LINE" "$HOME/.zprofile" || printf '\n%s\n' "$SHELLENV_LINE" >> "$HOME/.zprofile"

# Équivalent de add-apt-repository ppa:epitech/ppa + apt update.
brew update
brew tap "$TAP"

# Les Homebrew récents refusent de charger les formules d'un tap tiers tant
# qu'on ne lui a pas fait confiance. La question y/n est lue depuis le
# terminal : avec `curl | bash`, l'entrée standard est le script lui-même.
if brew commands --quiet 2>/dev/null | grep -x trust >/dev/null; then
    if [[ -r /dev/tty ]]; then
        brew trust "$TAP" </dev/tty
    else
        brew trust "$TAP"
    fi
fi

# Équivalent de apt install epitech-cpool epitech-emacs epitech-vim.
brew install "$TAP/epitech-cpool"
brew install "$TAP/epitech-emacs"
brew install "$TAP/epitech-vim"

# Ce que le paquet Debian fait en postinst (config emacs/vim, environnement).
epitech-cpool-setup
epitech-emacs-setup
epitech-vim-setup

# Runtime Docker pour banana (le plug-in Banana n'existe qu'en Linux amd64).
if ! command -v docker >/dev/null 2>&1; then
    case "$DOCKER_RUNTIME" in
        orbstack) brew install --cask orbstack ;;
        docker)   brew install --cask docker ;;
        colima)   brew install docker colima && colima start --arch x86_64 ;;
        none)     echo "Docker non installé (EPITECH_DOCKER=none) : banana ne fonctionnera pas." ;;
        *)        die "EPITECH_DOCKER inconnu : $DOCKER_RUNTIME" ;;
    esac
fi

# Équivalent de snap install teams-for-linux.
if [[ -z "${EPITECH_NO_TEAMS:-}" ]] && [[ ! -d "/Applications/Microsoft Teams.app" ]]; then
    brew install --cask microsoft-teams || echo "Teams non installé (tu peux le faire plus tard : brew install --cask microsoft-teams)."
fi

echo
echo "Installation terminée."
echo "  - Ouvre un nouveau terminal, puis lance : epitech-doctor"
echo "  - Coding style : ouvre OrbStack/Docker une première fois, puis 'banana' dans un projet."
