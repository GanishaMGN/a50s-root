#!/bin/bash
# ==========================================================================
# Build Image kernel A50s dengan initramfs Magisk tertanam.
#
# Pemakaian normal (di server Linux):
#     bash /root/a50s-kit/server/build_kernel.sh
#
# Variabel opsional:
#     KERNEL_DIR=/root/a50s-kernel
#     CONFIG_FILE=/root/a50s-kit/config/a50s-4.14.113.config
#     INITRAMFS_FILE=/root/a50s-kit/initramfs/magisk-31100-a50s.cpio.gz
#     TOOLCHAIN=/root/clang-r353983c
#     JOBS=4
#
# Hasil: $KIT_DIR/out/Image  (+ salinan bertimestamp)
# ==========================================================================
set -e

KIT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
K="${KERNEL_DIR:-/root/a50s-kernel}"
SRC_REPO="${SRC_REPO:-https://github.com/universal9611-dev/android_kernel_samsung_a50s.git}"
BRANCH="${BRANCH:-samsung-osrc}"
CFG="${CONFIG_FILE:-$KIT_DIR/config/a50s-4.14.113.config}"
INITRAMFS="${INITRAMFS_FILE:-$KIT_DIR/initramfs/magisk-31100-a50s.cpio.gz}"
TC="${TOOLCHAIN:-/root/clang-r353983c}"
CROSS="${CROSS:-aarch64-linux-gnu-}"
JOBS="${JOBS:-$(nproc)}"
INITRAMFS_DIR="${INITRAMFS_DIR:-/root/initramfs}"
PLATFORM_VERSION="${PLATFORM_VERSION:-11}"
LOG="${LOG:-/root/a50s-build.log}"

echo "=========================================================="
echo " BUILD KERNEL A50s + INITRAMFS MAGISK"
echo "=========================================================="
echo "source    : $K"
echo "config    : $CFG"
echo "initramfs : $INITRAMFS"
echo "toolchain : $TC"
echo "android   : PLATFORM_VERSION=$PLATFORM_VERSION (WAJIB, mengaktifkan opsi Samsung)"
echo "jobs      : $JOBS"
echo

# --------------------------------------------------------------------------
echo "== 1. Cek toolchain =="
if [ ! -x "$TC/bin/clang-9" ]; then
  echo "GAGAL: clang tidak ada di $TC"
  echo "Jalankan dulu: bash $KIT_DIR/server/setup_server.sh"
  exit 1
fi
if ! command -v "${CROSS}gcc" >/dev/null 2>&1; then
  echo "GAGAL: ${CROSS}gcc tidak ada."
  echo "Jalankan dulu: bash $KIT_DIR/server/setup_server.sh"
  exit 1
fi
export PATH="$TC/bin:$PATH"

# --------------------------------------------------------------------------
echo "== 2. Source kernel =="
if [ ! -d "$K" ]; then
  echo "   clone $SRC_REPO ($BRANCH) ..."
  git clone -b "$BRANCH" --depth 1 "$SRC_REPO" "$K"
fi
cd "$K"

# setlocalversion menambahkan '+' karena tree bukan git bersih.
# Memindahkan .git membuat nama versi kernel persis seperti stock.
if [ -d .git ]; then
  OFF="$(dirname "$K")/$(basename "$K").git-off"
  rm -rf "$OFF"
  mv .git "$OFF"
  echo "   .git dipindah ke $OFF (versi kernel tanpa '+')"
fi

# --------------------------------------------------------------------------
echo "== 3. Config =="
if [ ! -f "$CFG" ]; then
  echo "GAGAL: config tidak ada: $CFG"
  exit 1
fi
if cmp -s "$CFG" .config; then
  echo "   .config sudah sama, tidak disentuh"
else
  cp "$CFG" .config
  echo "   .config diganti dari kit"
fi

# --------------------------------------------------------------------------
echo "== 4. Siapkan initramfs =="
if ! gzip -t "$INITRAMFS" 2>/dev/null; then
  echo "GAGAL: initramfs bukan gzip yang valid: $INITRAMFS"
  exit 1
fi
rm -rf "$INITRAMFS_DIR"
mkdir -p "$INITRAMFS_DIR"
gzip -dc "$INITRAMFS" | ( cd "$INITRAMFS_DIR" && cpio -idm --quiet --no-absolute-filenames )
if [ ! -f "$INITRAMFS_DIR/init" ]; then
  echo "GAGAL: initramfs tidak memuat 'init' (magiskinit)"
  exit 1
fi
INIT_SIZE=$(stat -c %s "$INITRAMFS_DIR/init")
echo "   init/magiskinit : $INIT_SIZE byte"
echo "   total file      : $(find "$INITRAMFS_DIR" -type f | wc -l)"

# --------------------------------------------------------------------------
echo "== 5. Arahkan CONFIG_INITRAMFS_SOURCE =="
scripts/config --file .config --set-str CONFIG_INITRAMFS_SOURCE "$INITRAMFS_DIR"
grep -E '^CONFIG_INITRAMFS_(SOURCE|COMPRESSION)=' .config

# --------------------------------------------------------------------------
# PENTING: PLATFORM_VERSION wajib diberikan.
# Banyak opsi Samsung di-gate oleh `depends on ANDROID_MAJOR_VERSION >= "r"`,
# dan ANDROID_MAJOR_VERSION hanya terisi kalau PLATFORM_VERSION diset.
# Tanpa ini, opsi seperti CONFIG_HALL_NEW_NODE hilang diam-diam, node
# /sys/class/sec/hall_ic tidak dibuat, framework menganggap cover tertutup,
# dan layar terkunci di kecerahan 0 (tampak mati padahal hidup).
# --------------------------------------------------------------------------
echo "== 6. Pastikan opsi bergantung versi Android aktif =="
echo "   PLATFORM_VERSION=$PLATFORM_VERSION"
missing=0
for opt in HALL_NEW_NODE HALL_EVENT_REVERSE; do
  if scripts/config --file .config --state "$opt" | grep -q '^y$'; then
    echo "   [ok] CONFIG_$opt=y"
  else
    echo "   [!!] CONFIG_$opt TIDAK aktif"
    missing=1
  fi
done
if [ "$missing" = "1" ]; then
  echo "   Memperbaiki dengan olddefconfig + PLATFORM_VERSION..."
  scripts/config --file .config --set-str CONFIG_INITRAMFS_SOURCE "$INITRAMFS_DIR"
  make -s ARCH=arm64 CROSS_COMPILE="$CROSS" PLATFORM_VERSION="$PLATFORM_VERSION" \
       olddefconfig >/dev/null 2>&1 || true
  scripts/config --file .config --set-str CONFIG_INITRAMFS_SOURCE "$INITRAMFS_DIR"
  for opt in HALL_NEW_NODE HALL_EVENT_REVERSE; do
    if scripts/config --file .config --state "$opt" | grep -q '^y$'; then
      echo "   [ok] CONFIG_$opt=y"
    else
      echo "GAGAL: CONFIG_$opt masih tidak aktif. Config dasar tidak cocok."
      exit 1
    fi
  done
fi

# --------------------------------------------------------------------------
echo "== 7. Tambalan source =="
python3 "$KIT_DIR/server/apply_patches.py" "$K"

# --------------------------------------------------------------------------
echo "== 8. Build (bisa 20-60 menit) =="
echo "   log: $LOG"
set +e
make -j"$JOBS" ARCH=arm64 CROSS_COMPILE="$CROSS" CC=clang \
     CLANG_TRIPLE="$CROSS" HOSTCFLAGS="-fcommon" \
     PLATFORM_VERSION="$PLATFORM_VERSION" Image >"$LOG" 2>&1
RC=$?
set -e
echo "   selesai dengan kode $RC"
if [ $RC -ne 0 ]; then
  echo "----------------------------------------------------------"
  echo "BUILD GAGAL. Ringkasan error:"
  grep -nE "error:|Error [0-9]|undefined reference|No such file" "$LOG" | tail -15
  echo "----------------------------------------------------------"
  tail -15 "$LOG"
  exit $RC
fi

# --------------------------------------------------------------------------
echo "== 8. Verifikasi hasil =="
IMG="arch/arm64/boot/Image"
echo -n "   versi kernel    : "; cat include/config/kernel.release
ls -l "$IMG"
echo -n "   initramfs build : "; ls -l usr/initramfs_data.cpio.gz | awk '{print $5" byte"}'

python3 - "$IMG" <<'PY'
import sys

img_path = sys.argv[1]
gz_path = "usr/initramfs_data.cpio.gz"
img = open(img_path, "rb").read()
gz = open(gz_path, "rb").read()

needle = gz[:64]
pos = img.find(needle)
print("   ukuran Image    : %d byte" % len(img))
print("   offset ramdisk  : %d" % pos)
if pos < 0 or img[pos:pos + len(gz)] != gz:
    print("GAGAL: initramfs tidak ditemukan utuh di dalam Image")
    sys.exit(1)
print("   initramfs utuh  : ya")

# Pastikan initramfs memuat init (magiskinit)
import subprocess
names = subprocess.run(
    ["sh", "-c", "gzip -dc %s | cpio -it 2>/dev/null" % gz_path],
    capture_output=True, text=True).stdout.splitlines()
if "init" not in names:
    print("GAGAL: tidak ada entri 'init' di initramfs")
    sys.exit(1)
print("   entri init      : ada")
PY

mkdir -p "$KIT_DIR/out"
cp "$IMG" "$KIT_DIR/out/Image"
STAMP=$(date +%Y%m%d_%H%M%S)
cp "$IMG" "$KIT_DIR/out/Image_$STAMP"
echo
echo "=========================================================="
echo " SELESAI"
echo " Image : $KIT_DIR/out/Image"
echo " Salinan: $KIT_DIR/out/Image_$STAMP"
echo " sha256 : $(sha256sum "$IMG" | awk '{print $1}')"
echo "=========================================================="
