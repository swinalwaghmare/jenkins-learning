#!/usr/bin/env bash
set -e
sudo apt-get update
command -v docker >/dev/null || sudo apt-get install -y docker.io
sudo systemctl enable --now docker
sudo usermod -aG docker jenkins          # let Jenkins use Docker
sudo -u jenkins mkdir -p /var/lib/jenkins/.m2   # cache folder owned by jenkins
sudo systemctl restart jenkins           # needed to pick up the new group
sudo -u jenkins docker run --rm hello-world