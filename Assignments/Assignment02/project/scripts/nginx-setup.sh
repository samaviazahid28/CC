#!/bin/bash
set -euo pipefail

dnf update -y
dnf install -y nginx openssl

# Obtain the server public IP using IMDSv2
TOKEN=$(curl -fsS -X PUT \
  "http://169.254.169.254/latest/api/token" \
  -H "X-aws-ec2-metadata-token-ttl-seconds: 21600")

PUBLIC_IP=$(curl -fsS \
  -H "X-aws-ec2-metadata-token: $TOKEN" \
  http://169.254.169.254/latest/meta-data/public-ipv4)

# Create SSL certificate with IP Subject Alternative Name
openssl req -x509 -nodes -days 365 \
  -newkey rsa:2048 \
  -keyout /etc/pki/tls/private/nginx-selfsigned.key \
  -out /etc/pki/tls/certs/nginx-selfsigned.crt \
  -subj "/CN=$${PUBLIC_IP}" \
  -addext "subjectAltName=IP:$${PUBLIC_IP}"

chmod 600 /etc/pki/tls/private/nginx-selfsigned.key

# Create cache directory
mkdir -p /var/cache/nginx
chown -R nginx:nginx /var/cache/nginx

# Configure Nginx
cat > /etc/nginx/nginx.conf <<'EOF'
user nginx;
worker_processes auto;

error_log /var/log/nginx/error.log;
pid /run/nginx.pid;

events {
    worker_connections 1024;
}

http {
    limit_req_zone $binary_remote_addr zone=api_limit:10m rate=2r/s;
    include /etc/nginx/mime.types;
    default_type application/octet-stream;

    log_format cache_log '$remote_addr - $request '
                         'status=$status cache=$upstream_cache_status';

    access_log /var/log/nginx/access.log cache_log;

    sendfile on;
    keepalive_timeout 65;

    proxy_cache_path /var/cache/nginx
        levels=1:2
        keys_zone=my_cache:10m
        max_size=100m
        inactive=60m
        use_temp_path=off;

   upstream backend_servers {
    server ${backend_private_ips[0]}:80;
    server ${backend_private_ips[1]}:80;
    server ${backend_private_ips[2]}:80 backup;
}
    server {
        listen 80;
        server_name _;

        return 301 https://$host$request_uri;
    }

    server {
        listen 443 ssl;
        server_name _;

        ssl_certificate /etc/pki/tls/certs/nginx-selfsigned.crt;
        ssl_certificate_key /etc/pki/tls/private/nginx-selfsigned.key;

        add_header X-Frame-Options "SAMEORIGIN" always;
        add_header X-Content-Type-Options "nosniff" always;
        add_header Referrer-Policy "strict-origin-when-cross-origin" always;

        location / {
            proxy_pass http://backend_servers;
            proxy_set_header Host $host;
            proxy_set_header X-Real-IP $remote_addr;
            proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
            proxy_set_header X-Forwarded-Proto $scheme;

            proxy_cache my_cache;
            proxy_cache_valid 200 10m;
            add_header X-Cache-Status $upstream_cache_status always;
        }

        location /backend-check {
            limit_req zone=api_limit burst=3 nodelay;
            limit_req_status 429;
            proxy_pass http://backend_servers;
            proxy_set_header Host $host;
            proxy_set_header X-Real-IP $remote_addr;
            proxy_cache off;
        }

        location /health {
            default_type text/plain;
            return 200 "Nginx is healthy\n";
        }
    }
}
EOF

systemctl enable nginx
systemctl start nginx
