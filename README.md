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
| CPU A55 (little) | 1800 MHz | **1900 MHz** |
| GPU (Mali-G52) | 1000 MHz @ 950 mV | **1100 MHz @ 1000 mV** |

Tabel frekuensi yang **dipakai cpufreq** adalah versi non-PV
(`.../mach/mt6768/mtk_cpufreq_opp_table.h`), segmen **G75** (level 6 — chip MT6769/G85):

| Makro | Stok | OC |
|---|---|---|
| `CPU_DVFS_FREQ0_LL_G75` (A55) | 1800000 | **1900000** |
| `CPU_DVFS_FREQ0_L_G75` (A75) | 2000000 | **2100000** |
| `CPU_DVFS_VOLT0_VPROC1_G75` (A55) | 100625 (1.00625 V) | **103125** (+25 mV) |
| `CPU_DVFS_VOLT0_VPROC2_G75` (A75) | 108750 (1.0875 V) | **111250** (+25 mV) |

Tabel PV (`mtk_cpufreq_opp_pv_table.h`, `FY_G75Tbl`) juga disesuaikan ke 1900/2100
agar konsisten dengan tabel yang diprogram ke MCUPM. GPU:
`drivers/misc/mediatek/base/power/mt6768/mtk_gpufreq_core.h` (`SEG_GPU_DVFS_FREQ0`/`VOLT0`).

> Segmen tabel dipilih runtime dari eFuse "CPU level" via `_mt_cpufreq_get_cpu_level()`.
> Untuk realme moon / narzo 20 / narzo 30A nilainya CPU_LEVEL_6 (G75).

### Overclock refresh rate layar (~63 Hz)

Panel default ~59,5 Hz. Refresh dinaikkan dengan **hanya** menaikkan laju data DSI
di driver LCM, tanpa menyentuh porch (struktur frame tetap sama):

- `drivers/misc/mediatek/lcm/nt36525b_hlt_psc_ac_boe_hdp_dsi_vdo_lcm/nt36525b_hlt_psc_ac_boe_hdp_dsi_vdo_lcm.c`
  - `params->dsi.data_rate`: **733 → 780** (stok `vertical_sync_active=2`,
    `vertical_backporch=254`, `vertical_frontporch=10`, `horizontal_*` tidak diubah).

Karena periode satu frame = `Vtotal / pixel_clock`, dan `Vtotal` tetap
(2+254+10+1600 = 1866), fps naik proporsional dengan `data_rate`:
`59,5 Hz × (780/733) ≈ 63,4 Hz`.

Bukti pada device (build tersimpan `#9`):

- Register DSI0 tetap stok: `VSA=2 / VBP=254 / VFP=10 / VACT=1600` (Vtotal 1866).
- Register PLL `MIPITX_PLL_CON0` = `0x78000000`, persis PCW untuk `data_rate=780`
  (stok 733 = `0x70C4EC4E`) → pixel clock benar-benar naik di level hardware.
- `dumpsys SurfaceFlinger` (`VSyncTracker`): `For ideal period 16.67ms: period = 15.79ms`
  → **1 / 0,01579 s ≈ 63,3 Hz** (konsisten 3 sampel).
- Tidak ada error DSI/ESD di `dmesg`; `/proc/disp/dump` `frame_underrun:0`, `size_err:0`.

> **Jangan** mengubah porch (`vertical_backporch`/`vertical_frontporch`) untuk mengejar
> fps: panel ini butuh Vtotal tetap — mengubahnya menyebabkan glitch + warna kacau
> (terbukti pada dua iterasi sebelumnya). Ubah `data_rate` saja.
>
> Catatan: Android masih mengiklankan satu mode display 720×1600 @ 60,0 fps, jadi
> SurfaceFlinger tetap menjadwalkan komposisi pada 60 fps walaupun panel scan ~63 Hz.
> Refresh panel nyata tetap naik dan ini **stabil** (tanpa glitch).

## Bypass thermal limit

- Trip zone CPU (`drivers/misc/mediatek/thermal/mt6768/inc/tzcpu_initcfg.h`):
  - throttle `cpu00` 95 °C → **115 °C**
  - throttle `cpu03` 85 °C → **114 °C**
  - adaptive 65 °C → **113 °C**
  - shutdown HW tetap **117 °C** (pengaman)
- Adaptive AP cooler (`clatm_initcfg.h`, `mtk_cooler_atm.c`): target Tj 65/75 °C → **115 °C**
- Zone `mtktsAP` (`mtk_ts_bts.c`) sebelumnya di-set 100/90/54/52/50 °C oleh daemon vendor.
- Pengunci di driver (`mtk_ts_cpu_noBank.c`, `mtk_ts_bts.c`): setiap trip yang dikirim
  userspace dinaikkan ke floor initcfg, sehingga `thermald` (yang menulis 57/56 °C dari
  `/vendor/etc/.tp/thermal.conf` saat boot) tidak bisa menurunkan trip lagi.

> Efek: throttling praktis tidak aktif sampai mendekati batas shutdown hardware. Gunakan dengan sadar risiko panas.

## Lock frekuensi CPU/GPU

Di ROM ini node `scaling_min_freq`/`scaling_max_freq` bersifat **read-only (0444)**, jadi
kunci frekuensi dilakukan lewat PPM UT policy dan procfs gpufreq:

| Tujuan | Perintah (root) |
|---|---|
| CPU A55 1900 + A75 2100 (max) | `echo "0 0" > /proc/ppm/policy/ut_fix_freq_idx` |
| Contoh lain: A55 900 MHz (idx 12) + A75 1621 MHz (idx 6) | `echo "12 6" > /proc/ppm/policy/ut_fix_freq_idx` |
| GPU → 1100 MHz | `echo 1100000 > /proc/gpufreq/gpufreq_opp_freq` |
| Paksa 4 core/cluster | `echo "4 4" > /proc/ppm/policy/ut_fix_core_num` |
| Lepas semua kunci | `echo "-1 -1" > /proc/ppm/policy/ut_fix_freq_idx` + `echo 0 > /proc/gpufreq/gpufreq_opp_freq` |

Index OPP `0` = frekuensi tertinggi cluster (lihat `cat /proc/cpufreq/MT_CPU_DVFS_L/cpufreq_oppidx`).
Script siap pakai: `tools/freqlock/lock-freqs.sh` dan `tools/freqlock/unlock-freqs.sh`.

Modul siap flash: **`freq-lock-moon-OC-v1.0.zip`** (ada di Release `v1.1`, atau kemas sendiri
dari `tools/freqlock/module`). Pasang lewat KernelSU Manager / Magisk
(Modules → Install from storage), atau salin `tools/freqlock/module` ke
`/data/adb/modules/freq-lock`, lalu **reboot**. Nilai default: A55 1900 MHz,
A75 2100 MHz, GPU 1100 MHz; ubah variabel di `service.sh` untuk nilai lain.
Saat uninstall, `uninstall.sh` otomatis mengembalikan CPU/GPU ke DVFS dinamis.

Catatan:
- `echo N > /proc/cpufreq/MT_CPU_DVFS_LL/cpufreq_oppidx` **tidak** efektif di device ini —
  nilai ditimpa PPM policy (PWR_THRO/THERMAL/USER_LIMIT), jadi pakai jalur UT di atas.
- Kunci di frekuensi maksimum terus-menerus membuat panas dan baterai boros; thermal
  shutdown 117 °C tetap aktif sebagai pengaman.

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

> BakaSU di repo ini di-*vendor* di `drivers/kernelsu/` (lihat penanda `VENDORED`),
> lengkap dengan `drivers/kernelsu/uapi/` (header bersama `supercall.h`, `app_profile.h`,
> `feature.h`, `selinux.h`, `sulog.h`). Symlink `include/uapi` menunjuk ke folder tersebut;
> kalau `uapi/` hilang, build gagal di `preinit/runner/runner.c`.

Atau gunakan `./build.sh`.

## Rilis

- `v1.0-oc` — `MoonlightKernel-BakaSU-moon-OC.zip` (OC + thermal bypass, panel 60 Hz).
- `v1.1` — `MoonlightKernel-BakaSU-moon-OC-63Hz.zip` (build #9, panel ~63 Hz) +
  `freq-lock-moon-OC-v1.0.zip` (modul lock frekuensi CPU/GPU saat boot).

## Catatan

- Toolchain/`out/` tidak disertakan di repo ini.
- Untuk mengembalikan ke stok, cukup revert commit terkait.
