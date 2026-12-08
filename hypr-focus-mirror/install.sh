#!/usr/bin/env sh
# install.sh — install focus-mirror.sh to ~/.local/bin
set -eu
cd "$(dirname "$0")"
mkdir -p "$HOME/.local/bin"
cp focus-mirror.sh "$HOME/.local/bin/focus-mirror.sh"
chmod +x "$HOME/.local/bin/focus-mirror.sh"
echo "installed to $HOME/.local/bin/focus-mirror.sh"
echo "make sure ~/.local/bin is on your PATH"
