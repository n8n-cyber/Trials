#!/system/bin/sh
# Matikan HP otomatis jika sistem Android (system_server) hang/crash.
# Jalankan dengan root:  su -c "nohup setsid sh /path/crash_poweroff.sh >/dev/null 2>&1 &"
# Hentikan:              su -c 'kill $(cat /data/local/tmp/crash_poweroff.pid)'

INTERVAL=10      # jeda antar cek (detik)
TIMEOUT=10       # batas tunggu respons sistem (detik)
MAX_FAIL=3       # jumlah gagal berturut-turut sebelum HP dimatikan
LOG=/data/local/tmp/crash_poweroff.log
PIDFILE=/data/local/tmp/crash_poweroff.pid

[ "$(id -u)" = "0" ] || { echo "Harus dijalankan sebagai root (su)."; exit 1; }

echo $$ > "$PIDFILE"
until [ "$(getprop sys.boot_completed)" = "1" ]; do sleep 5; done
echo "$(date) watchdog aktif" >> "$LOG"

fail=0
while true; do
    if timeout "$TIMEOUT" cmd activity get-current-user >/dev/null 2>&1; then
        fail=0
    else
        fail=$((fail + 1))
        echo "$(date) sistem tidak merespons ($fail/$MAX_FAIL)" >> "$LOG"
    fi

    if [ "$fail" -ge "$MAX_FAIL" ]; then
        echo "$(date) mematikan HP" >> "$LOG"
        sync
        reboot -p
        sleep 15
        echo o > /proc/sysrq-trigger   # cadangan jika reboot -p macet
    fi
    sleep "$INTERVAL"
done
