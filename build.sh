#!/usr/bin/env bash
#
# Build script for MoonlightKernel (realme moon / narzo 20 / narzo 30A)
# - Kernel 4.14 (non-GKI, MTK mt6768)
# - BakaSU (KernelSU fork) + SUSFS + NoMount
#
# Requirements:
#   - Toolchain clang-13 (proton-clang) on PATH, e.g.
#       export PATH=/path/to/proton-clang/bin:$PATH
#   - host gcc/g++ (for host tools)
#   - 'bc' available on PATH
#
# Usage: ./build.sh [moon_defconfig]
#
set -euo pipefail

ROOT="$(cd "$(dirname "$0")" && pwd)"
cd "$ROOT"

DEFCONFIG="${1:-moon_defconfig}"
OUT="${OUT:-out}"
JOBS="${JOBS:-$(nproc --all)}"

# proton-clang ships an old linker that cannot link host tools against a
# modern glibc; force the host compiler for the host tools.
HOSTCC_CMD="${HOSTCC:-/usr/bin/gcc -B/usr/bin}"
HOSTCXX_CMD="${HOSTCXX:-/usr/bin/g++ -B/usr/bin}"

export ARCH=arm64

MAKE_ARGS=(
  -j"$JOBS"
  O="$OUT"
  ARCH=arm64
  HOSTCC="$HOSTCC_CMD"
  HOSTCXX="$HOSTCXX_CMD"
  CC=clang
  LD=ld.lld
  AR=llvm-ar
  NM=llvm-nm
  OBJCOPY=llvm-objcopy
  OBJDUMP=llvm-objdump
  STRIP=llvm-strip
  CLANG_TRIPLE=aarch64-linux-gnu-
  CROSS_COMPILE=aarch64-linux-gnu-
  CROSS_COMPILE_ARM32=arm-linux-gnueabi-
  CONFIG_NO_ERROR_ON_MISMATCH=y
)

echo ">> Generating .config from ${DEFCONFIG}"
make "${MAKE_ARGS[@]}" "$DEFCONFIG"

echo ">> Building Image.gz-dtb"
make "${MAKE_ARGS[@]}" Image.gz-dtb

echo
echo ">> Done: ${OUT}/arch/arm64/boot/Image.gz-dtb"
