#!/bin/bash
# Add the SweetMetal2 GPU driver and Apple's stock apps to an unbooted iOS root
# image (made by tools/mkiosroot.sh + tools/sweet-root-tweaks.py). Linux, sudo.
#
#   tools/root-gpu-apps.sh ROOT.img SweetMetal2.bundle
#
# The bundle is the joyeuse-gpu-userland artifact of the GPU userland workflow.
set -euo pipefail
[[ $# -eq 2 && -f $1 && -f $2/Info.plist ]] || { sed -n '2,8p' "$0"; exit 2; }
repo=$(cd "$(dirname "$0")/.." && pwd)
mnt=$(mktemp -d)
sudo mount -t hfsplus -o loop,force "$1" "$mnt"
trap 'sudo umount "$mnt" && rmdir "$mnt"' EXIT

dst=$mnt/System/Library/Extensions/SweetMetal2.bundle
[[ ! -e $dst ]] || { echo "driver already installed" >&2; exit 1; }
sudo mkdir -p "$(dirname "$dst")"
sudo cp -r "$2" "$dst"
sudo chown -R 0:0 "$dst"
sudo chmod -R u=rwX,go=rX "$dst"
sudo chmod 755 "$dst/SweetMetal2" "$dst"/*.dylib
sudo bash "$repo/gpu-userland/prepare-sweet-metal2-cache.sh" "$mnt"

# Stock apps that a real restore installs from this folder during setup.
sudo bash -c 'shopt -s nullglob; for app in "$1"/private/var/staged_system_apps/*.app; do mv -n "$app" "$1/Applications/"; done' _ "$mnt"
