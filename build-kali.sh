#!/usr/bin/env bash
# Build kali.erofs untuk unkernel. Butuh Linux, git, docker, dan alat build unkernel.
set -euo pipefail

# Pemakaian: sudo bash build-kali.sh [--user NAMA] [--host NAMA]
U=kali H=kali
while [ $# -gt 0 ]; do
  case $1 in
    --user) U=${2:?--user butuh nama}; shift 2 ;;
    --host) H=${2:?--host butuh nama}; shift 2 ;;
    *) echo "opsi tidak dikenal: $1" >&2; exit 1 ;;
  esac
done
[[ $U =~ ^[a-z][a-z0-9_-]*$ && $U != root ]] || { echo "nama user tidak valid: $U" >&2; exit 1; }
[[ $H =~ ^[a-zA-Z0-9][a-zA-Z0-9-]*$ ]] || { echo "hostname tidak valid: $H" >&2; exit 1; }
COMMIT=0f20c0710b13033d052ebf693d8bf69aa5c400b8
[ -d unkernel ] || { git clone https://github.com/pithings/unkernel && git -C unkernel checkout "$COMMIT"; }
cd unkernel
[ -f vendor/build/bundle/unkernel.wasm ] || ./setup.sh
[ "$(uname -m)" = aarch64 ] || docker run --privileged --rm tonistiigi/binfmt --install arm64

# 1. Rootfs: user uid 1000 + sudo tanpa password, format .tar.gz
docker build --platform linux/arm64 --build-arg U="$U" -t kali-uk - <<'DOCKER'
FROM kalilinux/kali-rolling
ARG U
RUN apt-get update && apt-get install -y sudo zsh kali-defaults nano bash-completion zsh-autosuggestions zsh-syntax-highlighting command-not-found nmap sqlmap curl wget whois dnsutils netcat-openbsd ffuf git && apt-get update && apt-get clean
RUN useradd -m -u 1000 -s /bin/bash -G sudo "$U" \
 && echo "$U ALL=(ALL) NOPASSWD: ALL" > /etc/sudoers.d/kw-user \
 && chmod 440 /etc/sudoers.d/kw-user
DOCKER
id=$(docker create --platform linux/arm64 kali-uk /bin/sh)
docker export "$id" | gzip > ../kali-rootfs.tar.gz
docker rm "$id"

# 2. Resep distro minimal (bukan salinan penuh resep Debian)
rm -rf guest/distro/kali
mkdir -p guest/distro/kali
echo 'KALI_VERSION=rolling' > guest/distro/kali/pins.sh
cat > guest/distro/kali/build.sh <<'RECIPE'
#!/usr/bin/env bash
set -euo pipefail
. "$(dirname "$0")/../../lib/env.sh"
. "$guest/lib/stage.sh"
. "$guest/lib/image.sh"
. "$guest/distro/kali/pins.sh"
umask 022
distro_unpack kali KALI
echo "$KALI_HOST" > "$stage/etc/hostname"
printf '127.0.0.1 localhost\n127.0.1.1 %s\n' "$KALI_HOST" > "$stage/etc/hosts"
# pinjam init, poweroff, reboot dari resep Debian
install_tree "$guest/distro/debian/rootfs/usr/local/sbin" "$stage/usr/local/sbin"
distro_images kali "$stage" "$KALI_TARBALL" "kali-$KALI_VERSION"
RECIPE
chmod +x guest/distro/kali/build.sh

# 3. Build (image lama dihapus supaya kegagalan tidak terlewat)
rm -f vendor/build/distro/kali.erofs
KALI_TARBALL="$PWD/../kali-rootfs.tar.gz" KALI_HOST="$H" KW_DISTRO_HINT=0 guest/build.sh distro kali || [ -f vendor/build/distro/kali.erofs ]
echo "Selesai. Jalankan dari folder unkernel:"
echo "node js/cli.ts --distro vendor/build/distro/kali.erofs --data kali-$U.img --append \"console=hvc0 rdinit=/init kw.user=$U\""
