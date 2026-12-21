# Moonlight Kernel — realme moon (narzo 20) · BakaSU + SUSFS + NoMount

Kernel 4.14 (non-GKI, MediaTek MT6768/MT6769) untuk **realme moon** (realme narzo 20 / narzo 30A).

## Fitur

- **BakaSU** (fork KernelSU) — mendukung multi-manager (BakaSU Manager, KernelSU Official, KOWX712/KernelSU)
- **SUSFS v2.4.0** — dengan seluruh fitur aktif:
  - `SUS_PATH`, `SUS_MOUNT`, `SUS_KSTAT`, `SUS_MAP`
  - `HIDE_KSU_SUSFS_SYMBOLS`
  - `SPOOF_UNAME`, `SPOOF_CMDLINE_OR_BOOTCONFIG`
  - `OPEN_REDIRECT`
  - `PRIORITY_UID_FILTER`
- **NoMount** (`CONFIG_NOMOUNT=y`)

## Overclock (opsional)

OC diterapkan langsung di tabel DVFS/GPU:

| Bagian | Stok | OC |
|---|---|---|
| CPU A75 (big) | 2000 MHz | **2100 MHz** |
| CPU A55 (little) | 1700 MHz | **1800 MHz** |
| GPU (Mali-G52) | 1000 MHz @ 950 mV | **1100 MHz @ 1000 mV** |

Tabel yang diubah (`drivers/misc/mediatek/base/power/cpufreq_v1/src/mach/mt6768/mtk_cpufreq_opp_pv_table.h`):
`FY_6768Tbl`, `FY_6768Tbl_v7`, `FY_G75Tbl` (entri puncak tiap cluster).
GPU: `drivers/misc/mediatek/base/power/mt6768/mtk_gpufreq_core.h`.

> Tabel dipilih runtime berdasarkan eFuse "CPU level". Tabel yang tidak cocok tidak terpengaruh.

## Bypass thermal limit

- Trip zone CPU (`drivers/misc/mediatek/thermal/mt6768/inc/tzcpu_initcfg.h`):
  - throttle `cpu00` 95 °C → **115 °C**
  - throttle `cpu03` 85 °C → **114 °C**
  - adaptive 65 °C → **113 °C**
  - shutdown HW tetap **117 °C** (pengaman)
- Adaptive AP cooler (`clatm_initcfg.h`, `mtk_cooler_atm.c`): target Tj 65/75 °C → **115 °C**

> Efek: throttling praktis tidak aktif sampai mendekati batas shutdown hardware. Gunakan dengan sadar risiko panas.

## Build

Butuh toolchain clang-13 (proton-clang) dan host gcc.

```bash
export PATH=/path/to/proton-clang/bin:$PATH
export ARCH=arm64

make O=out ARCH=arm64 \
  HOSTCC="/usr/bin/gcc -B/usr/bin" HOSTCXX="/usr/bin/g++ -B/usr/bin" \
  CC=clang LD=ld.lld AR=llvm-ar NM=llvm-nm OBJCOPY=llvm-objcopy \
  OBJDUMP=llvm-objdump STRIP=llvm-strip \
  CLANG_TRIPLE=aarch64-linux-gnu- \
  CROSS_COMPILE=aarch64-linux-gnu- CROSS_COMPILE_ARM32=arm-linux-gnueabi- \
  moon_defconfig

make -j$(nproc) O=out ARCH=arm64 \
  HOSTCC="/usr/bin/gcc -B/usr/bin" HOSTCXX="/usr/bin/g++ -B/usr/bin" \
  CC=clang LD=ld.lld AR=llvm-ar NM=llvm-nm OBJCOPY=llvm-objcopy \
  OBJDUMP=llvm-objdump STRIP=llvm-strip \
  CLANG_TRIPLE=aarch64-linux-gnu- \
  CROSS_COMPILE=aarch64-linux-gnu- CROSS_COMPILE_ARM32=arm-linux-gnueabi- \
  CONFIG_NO_ERROR_ON_MISMATCH=y
```

Hasil: `out/arch/arm64/boot/Image.gz-dtb` → kemas dengan AnyKernel3.

Atau gunakan `./build.sh`.

## Catatan

- Toolchain/`out/` tidak disertakan di repo ini.
- Untuk mengembalikan ke stok, cukup revert commit terkait.
