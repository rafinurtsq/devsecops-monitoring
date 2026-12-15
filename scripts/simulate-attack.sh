#!/bin/sh
# =============================================================
# Simulasi Traffic & Serangan — Pertemuan 13
# Dijalankan di dalam container (lihat service traffic-gen):
#   docker compose --profile simulate run --rm traffic-gen
#
# Yang dilakukan selama $DURATION detik (default 300 = 5 menit):
#   1. Traffic normal       : GET /, /api/status          -> 200
#   2. Scanning endpoint    : /.env, /wp-login.php, dll   -> 404
#   3. Unauthorized spike   : /api/protected, /api/admin  -> 401/403 (~90/menit)
#   4. Server error         : /api/error                  -> 500
#   5. SSH brute force      : tulis baris "Failed password" ke auth.log
#                             (~30/menit dari IP publik contoh)
#   6. Request dari IP publik contoh ditulis ke access.log agar
#      GeoIP enrichment di Logstash terlihat (IP privat Docker
#      tidak punya lokasi GeoIP).
#
# CATATAN: IP publik di bawah hanya CONTOH untuk simulasi lab,
# bukan tuduhan bahwa pemilik IP tersebut penyerang.
# =============================================================

DURATION=${DURATION:-300}
TARGET=${TARGET:-http://nginx}
ACCESS_LOG=/sim/nginx/access.log
AUTH_LOG=/sim/auth/auth.log

ATTACKER_IPS="61.177.172.140 185.220.101.45 45.33.32.156 91.240.118.172 103.152.220.15 194.26.29.120"
USERS="root admin test ubuntu oracle postgres guest pi user deploy"
SCAN_PATHS="/.env /wp-login.php /phpmyadmin /admin /.git/config /backup.zip /config.php /server-status"
UA_LIST="Mozilla/5.0+(X11;+Linux+x86_64) sqlmap/1.7.2 Nikto/2.5.0 python-requests/2.31 curl/8.4.0"

SEED=$(date +%s)
# Fungsi dipanggil TANPA $(...) agar SEED tidak hilang di subshell
rnd() {  # rnd N -> R = angka acak 0..N-1 (LCG, POSIX sh)
  SEED=$(( (SEED * 1103515245 + 12345) % 2147483648 ))
  R=$(( (SEED / 65536) % $1 ))
}
pick() { # pick "a b c" -> P = salah satu elemen acak
  set -- $1
  rnd $#
  shift $R
  P=$1
}
hit() { curl -s -o /dev/null -A "$2" "$TARGET$1"; }

mkdir -p /sim/auth
touch "$AUTH_LOG"

echo "[sim] Mulai simulasi selama ${DURATION}s ke $TARGET"
START=$(date +%s)
ROUND=0

while [ $(( $(date +%s) - START )) -lt "$DURATION" ]; do
  ROUND=$((ROUND + 1))

  # 1. Traffic normal (20 request)
  for i in 1 2 3 4 5 6 7 8 9 10; do
    hit "/" "Mozilla/5.0 (Windows NT 10.0; Win64; x64) Chrome/120.0"
    hit "/api/status" "Mozilla/5.0 (Macintosh) Safari/17.0"
  done

  # 2. Scanning -> 404 (8 request)
  for p in $SCAN_PATHS; do
    hit "$p" "Nikto/2.5.0"
  done

  # 3. Unauthorized spike -> 401/403 (15 request per ronde ~ 90/menit)
  for i in 1 2 3 4 5 6 7 8 9 10; do
    hit "/api/protected" "python-requests/2.31"
  done
  for i in 1 2 3 4 5; do
    hit "/api/admin" "sqlmap/1.7.2"
  done

  # 4. Server error -> 500 (3 request)
  for i in 1 2 3; do
    hit "/api/error" "Mozilla/5.0 (X11; Linux x86_64)"
  done

  # 5. SSH brute force: 5 baris Failed password per ronde (~30/menit)
  for i in 1 2 3 4 5; do
    pick "$ATTACKER_IPS"; ip=$P
    pick "$USERS"; user=$P
    rnd 20000; port=$(( 40000 + R ))
    rnd 30000; pid=$(( 1000 + R ))
    ts=$(date '+%b %e %H:%M:%S')
    rnd 3
    if [ "$R" -eq 0 ]; then
      echo "$ts lab-server sshd[$pid]: Invalid user $user from $ip port $port" >> "$AUTH_LOG"
      echo "$ts lab-server sshd[$pid]: Failed password for invalid user $user from $ip port $port ssh2" >> "$AUTH_LOG"
    else
      echo "$ts lab-server sshd[$pid]: Failed password for $user from $ip port $port ssh2" >> "$AUTH_LOG"
    fi
  done
  # sesekali login sah (admin kampus dari IP lokal)
  if [ $((ROUND % 6)) -eq 0 ]; then
    rnd 30000
    echo "$(date '+%b %e %H:%M:%S') lab-server sshd[$(( 1000 + R ))]: Accepted publickey for devops from 10.10.1.25 port 51122 ssh2" >> "$AUTH_LOG"
  fi

  # 6. Request dari IP publik contoh (untuk GeoIP & latency P95)
  for i in 1 2 3 4; do
    pick "$ATTACKER_IPS"; ip=$P
    pick "$SCAN_PATHS /api/protected /api/status /"; path=$P
    case "$path" in
      /api/protected) st=401 ;;
      /api/status|/) st=200 ;;
      *) st=404 ;;
    esac
    pick "$UA_LIST"; ua=$(echo "$P" | tr '+' ' ')
    rnd 1500; rt_ms=$(( 20 + R ))
    rt=$(printf '%d.%03d' $((rt_ms / 1000)) $((rt_ms % 1000)))
    ts=$(date '+%d/%b/%Y:%H:%M:%S +0000')
    echo "$ip - - [$ts] \"GET $path HTTP/1.1\" $st 153 \"-\" \"$ua\" \"-\" $rt" >> "$ACCESS_LOG"
  done

  ELAPSED=$(( $(date +%s) - START ))
  echo "[sim] ronde $ROUND selesai (t=${ELAPSED}s) — failed SSH total: $(grep -c 'Failed password' "$AUTH_LOG")"
  sleep 10
done

echo "[sim] Simulasi selesai. Cek Prometheus Alerts, Grafana, dan Kibana."
