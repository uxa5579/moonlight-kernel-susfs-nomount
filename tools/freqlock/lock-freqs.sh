#!/system/bin/sh
# lock-freqs.sh - kunci frekuensi CPU per cluster + GPU.
#
# Di ROM realme moon, sysfs scaling_min_freq/scaling_max_freq bersifat read-only
# (0444), jadi kunci dilakukan lewat PPM UT policy + proc gpufreq.
#
# Pemakaian:
#   sh lock-freqs.sh [LL_idx] [L_idx] [gpu_khz] [core_num]
#
#   LL_idx  = index OPP cluster A55 (0 = tertinggi 1900000)
#   L_idx   = index OPP cluster A75 (0 = tertinggi 2100000)
#   gpu_khz = frekuensi GPU yang dikunci (0 = jangan kunci GPU)
#   core_num= jumlah core per cluster (opsional, mis. 4; kosong = tidak diubah)
#
# Contoh:
#   sh lock-freqs.sh 0 0 1100000      # kunci semua di maksimum (default)
#   sh lock-freqs.sh 0 0 1100000 4    # + paksa 4 core per cluster
#   sh lock-freqs.sh 12 6 0           # CPU0 900 MHz, CPU6 1621 MHz, GPU bebas
#
# Lepas kunci: sh unlock-freqs.sh

LL_IDX=${1:-0}
L_IDX=${2:-0}
GPU=${3:-1100000}
CORES=${4:-}

# Pastikan UT policy aktif (cari index PPM_POLICY_UT di /proc/ppm/policy_status)
UT_IDX=$(awk '/PPM_POLICY_UT:/{gsub(/[\[\]]/,"",$1); print $1}' /proc/ppm/policy_status)
if [ -n "$UT_IDX" ]; then
	echo "$UT_IDX 1" > /proc/ppm/policy_status
fi

echo "== lock CPU: LL(A55) idx=$LL_IDX, L(A75) idx=$L_IDX =="
echo "$LL_IDX $L_IDX" > /proc/ppm/policy/ut_fix_freq_idx

if [ -n "$CORES" ]; then
	echo "== lock core: $CORES per cluster =="
	echo "$CORES $CORES" > /proc/ppm/policy/ut_fix_core_num
fi

if [ "$GPU" != "0" ]; then
	echo "== lock GPU: $GPU kHz =="
	echo "$GPU" > /proc/gpufreq/gpufreq_opp_freq
fi

sleep 1
echo "== hasil =="
echo "cpu0 (A55) cur=$(cat /sys/devices/system/cpu/cpu0/cpufreq/scaling_cur_freq) kHz"
echo "cpu6 (A75) cur=$(cat /sys/devices/system/cpu/cpu6/cpufreq/scaling_cur_freq) kHz"
[ "$CORES" != "" ] && cat /proc/ppm/policy/ut_fix_core_num
cat /proc/ppm/policy/ut_fix_freq_idx
[ "$GPU" != "0" ] && cat /proc/gpufreq/gpufreq_opp_freq
