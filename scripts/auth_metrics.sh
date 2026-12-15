#!/bin/sh
# =============================================================
# auth-log-exporter (busybox) — Pertemuan 13
# Membaca auth.log, menghitung event SSH, lalu menulis metric
# format Prometheus ke textfile collector node-exporter.
# Metric: auth_failed_total, auth_invalid_user_total,
#         auth_accepted_total  (counter, dibaca tiap 10 detik)
# =============================================================
LOG=/var/log/auth-sim/auth.log
OUT=/textfile/auth.prom

while true; do
  if [ -f "$LOG" ]; then
    failed=$(grep -c "Failed password" "$LOG")
    invalid=$(grep -c "Invalid user" "$LOG")
    accepted=$(grep -c "Accepted " "$LOG")
  else
    failed=0; invalid=0; accepted=0
  fi

  cat > "$OUT.tmp" <<EOF
# HELP auth_failed_total Total failed SSH password attempts parsed from auth.log
# TYPE auth_failed_total counter
auth_failed_total ${failed:-0}
# HELP auth_invalid_user_total Total SSH attempts with invalid username
# TYPE auth_invalid_user_total counter
auth_invalid_user_total ${invalid:-0}
# HELP auth_accepted_total Total successful SSH logins
# TYPE auth_accepted_total counter
auth_accepted_total ${accepted:-0}
EOF
  mv "$OUT.tmp" "$OUT"
  sleep 10
done
