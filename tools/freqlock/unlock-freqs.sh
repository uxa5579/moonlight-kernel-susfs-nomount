#!/system/bin/sh
# unlock-freqs.sh - lepas kunci frekuensi CPU & GPU, kembali ke DVFS dinamis.

echo "== lepas kunci freq PPM =="
echo "-1 -1" > /proc/ppm/policy/ut_fix_freq_idx
echo "-1 -1" > /proc/ppm/policy/ut_fix_core_num

echo "== lepas kunci GPU =="
echo 0 > /proc/gpufreq/gpufreq_opp_freq

# Kalau sebelumnya sempat menulis scaling_min/max, kembalikan ke batas bawaan.
for p in /sys/devices/system/cpu/cpufreq/policy*; do
	[ -d "$p" ] || continue
	# Di ROM ini scaling_*_freq read-only (0444), jadi hanya ditulis kalau memang bisa.
	( cat "$p/cpuinfo_max_freq" > "$p/scaling_max_freq" ) 2>/dev/null
	( cat "$p/cpuinfo_min_freq" > "$p/scaling_min_freq" ) 2>/dev/null
done

sleep 1
echo "== hasil =="
cat /proc/ppm/policy/ut_fix_freq_idx
cat /proc/ppm/policy/ut_fix_core_num
cat /proc/gpufreq/gpufreq_opp_freq
echo "cpu0 cur=$(cat /sys/devices/system/cpu/cpu0/cpufreq/scaling_cur_freq) kHz"
echo "cpu6 cur=$(cat /sys/devices/system/cpu/cpu6/cpufreq/scaling_cur_freq) kHz"
