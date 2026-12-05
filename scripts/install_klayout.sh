#!/bin/sh

set -e

if [ "$(dpkg --print-architecture)" = "amd64" ]; then
  curl -o /tmp/klayout.deb https://www.klayout.org/downloads/Ubuntu-22/klayout_$KLAYOUT_VERSION-1_amd64.deb
  sudo apt-get install -y /tmp/klayout.deb
  rm /tmp/klayout.deb
else
  # Upstream publishes Ubuntu packages for amd64 only. Build the same version.
  sudo apt-get install -y build-essential qtbase5-dev qttools5-dev qttools5-dev-tools \
    libqt5svg5-dev libqt5xmlpatterns5-dev qtmultimedia5-dev libqt5designer5 \
    ruby ruby-dev python3-dev zlib1g-dev libgit2-dev
  git clone --depth 1 --branch "v${KLAYOUT_VERSION}" https://github.com/KLayout/klayout.git /tmp/klayout
  cd /tmp/klayout
  sudo ./build.sh -j"$(nproc)" -prefix /usr/local
  cd /
  sudo rm -rf /tmp/klayout
fi

# Add icon to the desktop
mkdir -p ~/Desktop
cat << EOF > ~/Desktop/klayout.desktop
[Desktop Entry]
Exec=klayout %f
Name=KLayout
Comment=Layout Viewer
Icon=klayout
Type=Application
Categories=Development;Engineering;Electronics;
EOF
gio set ~/Desktop/klayout.desktop metadata::trusted true
chmod a+x ~/Desktop/klayout.desktop
