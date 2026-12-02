#!/bin/sh
# One-time host preparation for this stack. Asks for the sudo password.
set -eu

# Free the 16 GB pacman package cache so the 19 GB model fits on /.
yes | sudo pacman -Scc

# Use docker without sudo.
sudo usermod -aG docker "$USER"

# Let containers use the NVIDIA GPU.
sudo pacman -S --needed --noconfirm nvidia-container-toolkit
sudo nvidia-ctk runtime configure --runtime=docker
sudo systemctl restart docker

echo
echo "Host is ready."
