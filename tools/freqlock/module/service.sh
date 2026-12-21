#!/system/bin/sh
# Kunci frekuensi saat boot.
# Ubah nilai di bawah (index OPP; 0 = frekuensi tertinggi cluster).
# LL = cluster A55 (cpu0-cpu5), L = cluster A75 (cpu6-cpu7).

LL_IDX=0        # 0 = 1900000 kHz (max OC)
L_IDX=0         # 0 = 2100000 kHz (max OC)
GPU_KHZ=1100000 # frekuensi GPU; 0 = free-run
CORE_NUM=       # mis. 4 untuk paksa 4 core/cluster; kosong = biarkan

# Tunggu node PPM & gpufreq siap
i=0
while [ $i -lt 30 ]; do
	[ -e /proc/ppm/policy/ut_fix_freq_idx ] && break
	sleep 1
	i=$((i + 1))
done

UT_IDX=$(awk '/PPM_POLICY_UT:/{gsub(/[\[\]]/,"",$1); print $1}' /proc/ppm/policy_status)
[ -n "$UT_IDX" ] && echo "$UT_IDX 1" > /proc/ppm/policy_status

echo "$LL_IDX $L_IDX" > /proc/ppm/policy/ut_fix_freq_idx
[ -n "$CORE_NUM" ] && echo "$CORE_NUM $CORE_NUM" > /proc/ppm/policy/ut_fix_core_num

if [ "$GPU_KHZ" != "0" ]; then
	echo "$GPU_KHZ" > /proc/gpufreq/gpufreq_opp_freq
fi
