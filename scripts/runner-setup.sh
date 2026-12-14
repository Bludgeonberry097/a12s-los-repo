#!/usr/bin/env bash
# чистка раннера, swap, сжатый btrfs, зависимости
set -euo pipefail
sudo rm -rf /usr/share/dotnet /usr/local/lib/android /opt/ghc /usr/local/.ghcup \
  /opt/hostedtoolcache /usr/share/swift /usr/local/share/boost /usr/local/julia* /opt/az
sudo docker system prune -af >/dev/null
sudo swapoff -a; sudo rm -f /swapfile /mnt/swapfile
sudo fallocate -l 32G /swapfile && sudo chmod 600 /swapfile
sudo mkswap /swapfile >/dev/null && sudo swapon /swapfile
FREE=$(df --output=avail -BG / | tail -1 | tr -dc 0-9)
sudo fallocate -l $((FREE-6))G /forge.img
sudo mkfs.btrfs -q /forge.img
sudo mkdir -p "$TOP" && sudo mount -o loop,compress-force=zstd:3,noatime /forge.img "$TOP"
sudo chown "$USER" "$TOP"

sudo apt-get update -qq
sudo apt-get install -y -qq bc bison build-essential ccache curl flex g++-multilib gcc-multilib \
  git-lfs gnupg gperf imagemagick lib32readline-dev lib32z1-dev lz4 libssl-dev libxml2-utils \
  lzop pngcrush rsync schedtool squashfs-tools xsltproc zip zlib1g-dev
mkdir -p ~/bin && curl -fsS https://storage.googleapis.com/git-repo-downloads/repo > ~/bin/repo
chmod +x ~/bin/repo && echo "$HOME/bin" >> "$GITHUB_PATH"
git config --global user.name ci && git config --global user.email ci@localhost
git lfs install
sudo sysctl -w kernel.apparmor_restrict_unprivileged_userns=0
df -h / "$TOP"; free -h; nproc
