# =============================================================
# prometheus-nginxlog-exporter — metrics dari nginx access.log
# Metric yang dihasilkan (namespace "nginxlog"):
#   nginxlog_http_response_count_total{method,status}
#   nginxlog_http_response_time_seconds_hist_bucket{...,le}
# Di prometheus.yml metric ini di-rename menjadi:
#   http_requests_total, http_req_duration_bucket/_sum/_count
# agar query PromQL di modul praktikum bisa dipakai apa adanya.
# =============================================================

listen {
  port    = 4040
  address = "0.0.0.0"
}

namespace "nginxlog" {
  # HARUS sama persis dengan log_format "main" di nginx/nginx.conf
  format = "$remote_addr - $remote_user [$time_local] \"$request\" $status $body_bytes_sent \"$http_referer\" \"$http_user_agent\" \"$http_x_forwarded_for\" $request_time"

  source {
    files = ["/var/log/nginx/access.log"]
  }

  labels {
    app = "nginx-app"
  }

  histogram_buckets = [.005, .01, .025, .05, .1, .25, .5, 1, 2.5, 5, 10]
}
