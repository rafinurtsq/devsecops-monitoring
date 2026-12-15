# Perbaikan dari File Asli Dosen

Catatan ini bisa dipakai untuk bagian **"Kendala yang dihadapi"** di laporan.

| # | File | Masalah di file asli | Perbaikan |
|---|------|----------------------|-----------|
| 1 | `.env` | Tidak ada; `docker-compose.yml` butuh `*_PORT`, `GRAFANA_VERSION` → compose error / port kosong | Dibuat `.env.example` lengkap (salin ke `.env`) |
| 2 | `docker-compose.yml` (Kibana) | Kibana 8.x menolak `ELASTICSEARCH_USERNAME=elastic` (superuser dilarang) → Kibana gagal start | Tambah service `setup` yang men-set password `kibana_system`, Kibana login pakai `kibana_system` |
| 3 | `docker-compose.yml` (Kibana) | Tidak ada encryption key → Detection Rules / Alerting di Kibana SIEM tidak bisa dipakai | Tambah `XPACK_ENCRYPTEDSAVEDOBJECTS_ENCRYPTIONKEY` dkk. |
| 4 | `docker-compose.yml` (Kibana) | Healthcheck `/api/status` butuh login → status selalu unhealthy | Healthcheck cek redirect 302 ke halaman login |
| 5 | `docker-compose.yml` (Prometheus) | Image `latest` = Prometheus 3.x; flag `--web.console.*` sudah dihapus → container crash | Flag dihapus, image di-pin `v3.1.0` |
| 6 | `docker-compose.yml` (Grafana) | `GF_ALERTING_ENABLED=true` (legacy alerting) tidak didukung Grafana 11+ | Dihapus, pakai Unified Alerting |
| 7 | `docker-compose.yml` (node-exporter) | Mount `/:/host:ro,rslave` error di Docker Desktop (Mac/Windows) | Diganti `/:/host:ro` |
| 8 | `prometheus.yml` / dashboard | `nginx-prometheus-exporter` (stub_status) **tidak punya** label `status` dan histogram latency → panel HTTP 5xx, alert 401 spike, P95 selalu kosong | Tambah `nginxlog-exporter` (baca access.log) + rename metric jadi `http_requests_total` & `http_req_duration_bucket` sesuai modul |
| 9 | `security_rules.yml` | Metric `node_failed_login_total` / `auth_failed_total` tidak di-export siapapun | Tambah `auth-log-exporter` → menghitung "Failed password" di auth.log → textfile collector node-exporter |
| 10 | `filebeat.yml` | Tidak ada input auth.log (SSH) padahal pipeline memproses `log_type: auth` | Tambah input `ssh-auth` |
| 11 | `filebeat.yml` | Input `container` + `autodiscover` membaca file yang sama → dokumen duplikat | Autodiscover dihapus |
| 12 | `security.conf` | Logstash 8 default ECS mode → Grok `COMBINEDAPACHELOG` menghasilkan `[source][address]`, bukan `clientip`/`response` → GeoIP & konversi integer gagal | `ecs_compatibility => disabled` |
| 13 | `security.conf` | Field `agent` (object Filebeat) bentrok dengan `agent` (User-Agent string) | `[agent]` Filebeat dihapus sebelum grok |
| 14 | `security.conf` | Field `message` dihapus & tidak ada `ssh_message` → query KQL/DSL di modul tidak bisa dipakai | `message` disimpan, tambah `ssh_message` |
| 15 | `datasources.yml` | Password Elasticsearch di-hardcode (`StrongPass@123`) — secret di repo | Diambil dari env `$ELASTIC_PASSWORD` |
| 16 | `alertmanager.yml` | Webhook ke `localhost:5001` (tidak ada apa-apa) → notifikasi gagal terkirim | Tambah container `webhook-receiver` sebagai contact point |
| 17 | `nginx.conf` | Tidak ada endpoint 5xx & tidak ada `$request_time` di log | Tambah `/api/error` (500), `/api/admin` (403), `$request_time` |
| 18 | Semua port | Di-bind ke `0.0.0.0` → Elasticsearch/Kibana terbuka ke jaringan kampus | Bind ke `127.0.0.1` saja |
