#!/usr/bin/bash -ex
sudo dnf group install --setopt=install_weak_deps=False -y multimedia
sudo dnf group install --setopt=install_weak_deps=False -y java
sudo dnf group install --setopt=install_weak_deps=False -y firefox

distrobox-export --app "JDownloader 2"
distrobox-export --app firefox

sudo dnf install --setopt=install_weak_deps=False -y https://mirrors.rpmfusion.org/free/fedora/rpmfusion-free-release-$(rpm -E %fedora).noarch.rpm
sudo dnf swap --setopt=install_weak_deps=False -y ffmpeg-free ffmpeg --allowerasing
sudo dnf update --setopt=install_weak_deps=False -y @multimedia --exclude=PackageKit-gstreamer-plugin

sudo dnf install --setopt=install_weak_deps=False -y unrar
