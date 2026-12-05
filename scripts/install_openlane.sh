#!/bin/sh

set -e

# docker install instructions from https://docs.docker.com/engine/install/ubuntu/
# need a newer one than the stock
sudo apt-get install -y ca-certificates curl
sudo install -m 0755 -d /etc/apt/keyrings
sudo curl -fsSL https://download.docker.com/linux/ubuntu/gpg -o /etc/apt/keyrings/docker.asc
sudo chmod a+r /etc/apt/keyrings/docker.asc

echo \
  "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.asc] https://download.docker.com/linux/ubuntu \
    $(. /etc/os-release && echo "$VERSION_CODENAME") stable" | \
      sudo tee /etc/apt/sources.list.d/docker.list > /dev/null
sudo apt-get update
sudo apt-get install -y docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin      

# groups
sudo groupadd -f docker 
sudo usermod -aG docker $USER
newgrp docker
# newgrp doesn't work so hack
sudo chmod 666 /var/run/docker.sock

# then openlane
export OPENLANE_ROOT=~/openlane

git clone --depth=1 --branch $OPENLANE_TAG https://github.com/The-OpenROAD-Project/OpenLane.git $OPENLANE_ROOT
cd $OPENLANE_ROOT
if [ "$(dpkg --print-architecture)" = "amd64" ]; then
  make pull-openlane
else
  # efabless/openlane publishes amd64 images. Run them on arm64 through qemu.
  sudo apt-get install -y qemu-user-static binfmt-support
  docker pull --platform linux/amd64 "efabless/openlane:${OPENLANE_TAG}"
  echo 'export DOCKER_DEFAULT_PLATFORM=linux/amd64' | sudo tee /etc/profile.d/openlane-docker-platform.sh >/dev/null
  if ! grep -q DOCKER_DEFAULT_PLATFORM /etc/bash.bashrc; then
    echo 'export DOCKER_DEFAULT_PLATFORM=linux/amd64' | sudo tee -a /etc/bash.bashrc >/dev/null
  fi
fi

# setup env vars
echo 'export OPENLANE_ROOT=~/openlane' >> ~/.profile 
echo "export OPENLANE_TAG=$OPENLANE_TAG" >> ~/.profile
echo "export OPENLANE_IMAGE_NAME=efabless/openlane:$OPENLANE_TAG" >> ~/.profile
