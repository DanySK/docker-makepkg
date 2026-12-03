# syntax=docker/dockerfile:1
FROM archlinux:base-devel@sha256:40d14ac9db5af04f695eacd82a53181ad685fecc2534a66e05a51182a077cbd5

COPY --chmod=755 run.sh /run.sh

# * Install needed packages, create the builder user, and clean up in the same layer
RUN <<EOF
set -eux
pacman -Syyu --noconfirm --needed \
  archlinux-keyring \
  base-devel \
  binutils \
  cmake \
  debugedit \
  fakeroot \
  git \
  jq \
  namcap \
  pacman-contrib \
  pkgconf \
  python \
  rsync \
  rust \
  sudo
# makepkg cannot (and should not) be run as root
useradd -m builder
# Allow builder to run as root (to install dependencies)
echo "builder ALL=(ALL) NOPASSWD: ALL" > /etc/sudoers.d/builder
paccache -rk 0
rm -rf /var/cache/pacman/pkg/* ~/.cache
EOF

# * Continue execution as builder
USER builder
WORKDIR /home/builder

# * Auto-fetch GPG keys (for checking signatures)
RUN <<EOF
set -eux
mkdir .gnupg
echo "keyserver-options auto-key-retrieve" > .gnupg/gpg.conf
find ~/.gnupg -type f -exec chmod 600 {} \;
find ~/.gnupg -type d -exec chmod 700 {} \;
EOF

# * Install paru for AUR deps, then clean up in the same layer
COPY --chown=builder:builder paru /home/builder/paru
RUN <<EOF
set -eux
cd paru
makepkg --syncdeps --install --clean --noconfirm
cd ..
paru --help
namcap -v
rm -rf paru ~/.cargo ~/.cache
sudo paccache -rk 0
paru -Sccd --noconfirm
EOF

# Build the package
WORKDIR /pkg
ENTRYPOINT ["/bin/bash"]
CMD ["/run.sh"]
