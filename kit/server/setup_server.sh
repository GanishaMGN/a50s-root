#!/bin/bash
# ==========================================================================
# Siapkan server Linux (Ubuntu/Debian) untuk build kernel A50s.
# Jalankan SEKALI saja per server. Kalau build_kernel.sh sudah bisa jalan,
# script ini tidak perlu dijalankan lagi.
#
#     bash server/setup_server.sh
# ==========================================================================
set -e
export DEBIAN_FRONTEND=noninteractive

echo "== 1. Paket build =="
apt-get update
apt-get install -y --no-install-recommends \
  git build-essential bc bison flex libssl-dev libelf-dev \
  lz4 zstd cpio python3 wget curl ca-certificates \
  gcc-aarch64-linux-gnu binutils-aarch64-linux-gnu

TC="${TOOLCHAIN:-/root/clang-r353983c}"
echo
echo "== 2. Toolchain clang r353983c (Android 10) =="
if [ -x "$TC/bin/clang-9" ]; then
  echo "   sudah ada: $TC"
else
  URL="${CLANG_URL:-https://android.googlesource.com/platform/prebuilts/clang/host/linux-x86/+archive/refs/tags/android-10.0.0_r47/clang-r353983c.tar.gz}"
  echo "   unduh: $URL"
  mkdir -p "$TC"
  curl -fL --retry 3 --retry-delay 3 -o /root/clang-r353983c.tar.gz "$URL"
  tar -xzf /root/clang-r353983c.tar.gz -C "$TC"
fi

# 'clang' bawaan AOSP adalah wrapper python yang butuh python2.
# Ganti dengan symlink langsung ke clang-9 supaya tidak bergantung python.
cd "$TC/bin"
if [ ! -L clang ]; then
  [ -f clang ] && mv -f clang clang.wrapper.py
  ln -sf clang-9 clang
fi
if [ ! -L clang++ ]; then
  [ -f clang++ ] && mv -f clang++ clang++.wrapper.py
  ln -sf clang-9 clang++
fi

echo
echo "== 3. Verifikasi =="
"$TC/bin/clang" --version | head -2
echo -n "cross compiler : "
aarch64-linux-gnu-gcc --version | head -1
echo
echo "== Server siap. Lanjut: bash server/build_kernel.sh =="
