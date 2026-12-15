# DevSecOps Monitoring Stack — Pertemuan 13
## Security Monitoring & Observability dengan ELK + Prometheus + Grafana

**Mata Kuliah:** DevSecOps — STT Nurul Fikri
**Dosen:** April Rustianto, S.Komp., M.T., CCIE

## Arsitektur

```
LOG PIPELINE     : nginx / auth.log / docker logs -> Filebeat -> Logstash (Grok+GeoIP) -> Elasticsearch -> Kibana SIEM
METRICS PIPELINE : node-exporter, nginx-exporter, nginxlog-exporter, blackbox -> Prometheus -> Alertmanager -> webhook
VISUALIZATION    : Prometheus + Elasticsearch -> Grafana (dashboard + unified alerting -> webhook)
```

## Struktur Direktori

```
devsecops-monitoring/
├── .env.example                  # salin ke .env
├── docker-compose.yml
├── .github/workflows/deploy-monitoring.yml
├── logstash/pipeline/security.conf
├── filebeat/filebeat.yml
├── prometheus/
│   ├── prometheus.yml
│   ├── alertmanager.yml
│   ├── nginxlog-exporter.hcl
│   ├── blackbox/blackbox.yml
│   ├── rules/security_rules.yml
│   └── tests/security_rules_test.yml
├── grafana/
│   ├── provisioning/{datasources,dashboards,alerting}/
│   └── dashboards/security.json
├── nginx/{nginx.conf,html/,logs/}
├── logs/auth/                    # auth.log (simulasi SSH)
└── scripts/{simulate-attack.sh,auth_metrics.sh}
```

## Cara Menjalankan

```bash
cp .env.example .env                 # lalu ganti password
docker compose up -d                 # tunggu 2-4 menit
docker compose ps                    # semua Up / healthy (es-setup: Exited (0))
docker compose --profile simulate run --rm traffic-gen   # simulasi serangan 5 menit
```

## URL Layanan (hanya dari localhost)

| Service | URL | Credentials |
|---------|-----|-------------|
| Kibana | http://localhost:5601 | elastic / (ELASTIC_PASSWORD) |
| Elasticsearch | http://localhost:9200 | elastic / (ELASTIC_PASSWORD) |
| Prometheus | http://localhost:9090 | - |
| Alertmanager | http://localhost:9093 | - |
| Grafana | http://localhost:3000 | admin / (GRAFANA_PASSWORD) |
| Nginx App | http://localhost (NGINX_PORT) | - |
| Webhook log | `docker compose logs -f webhook-receiver` | - |

Daftar perbaikan terhadap file asli: lihat `CHANGELOG-PERBAIKAN.md`.
