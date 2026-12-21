#!/system/bin/sh
# Dilepas saat modul di-uninstall: kembalikan CPU/GPU ke DVFS dinamis.
echo "-1 -1" > /proc/ppm/policy/ut_fix_freq_idx 2>/dev/null
echo "-1 -1" > /proc/ppm/policy/ut_fix_core_num 2>/dev/null
echo 0 > /proc/gpufreq/gpufreq_opp_freq 2>/dev/null
