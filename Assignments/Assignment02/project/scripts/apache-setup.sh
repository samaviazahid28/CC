
#!/bin/bash
set -euo pipefail

# Install Apache
dnf update -y
dnf install -y httpd

# Set server hostname
hostnamectl set-hostname "${server_name}"

# Get IMDSv2 token
TOKEN=$(curl -fsS -X PUT \
  "http://169.254.169.254/latest/api/token" \
  -H "X-aws-ec2-metadata-token-ttl-seconds: 21600")

# Retrieve EC2 metadata
INSTANCE_ID=$(curl -fsS \
  -H "X-aws-ec2-metadata-token: $TOKEN" \
  http://169.254.169.254/latest/meta-data/instance-id)

PRIVATE_IP=$(curl -fsS \
  -H "X-aws-ec2-metadata-token: $TOKEN" \
  http://169.254.169.254/latest/meta-data/local-ipv4)

PUBLIC_IP=$(curl -fsS \
  -H "X-aws-ec2-metadata-token: $TOKEN" \
  http://169.254.169.254/latest/meta-data/public-ipv4)

PUBLIC_DNS=$(curl -fsS \
  -H "X-aws-ec2-metadata-token: $TOKEN" \
  http://169.254.169.254/latest/meta-data/public-hostname)

HOSTNAME=$(hostname)
CURRENT_DATE=$(date)

# Create Apache webpage
cat > /var/www/html/index.html <<EOF
<!DOCTYPE html>
<html>
<head>
    <title>Assignment 02 - Backend Server</title>
    <style>
        body {
            font-family: Arial, sans-serif;
            background: #eef2f7;
            text-align: center;
            padding: 40px;
        }
        .container {
            background: white;
            padding: 30px;
            border-radius: 12px;
            max-width: 700px;
            margin: auto;
            box-shadow: 0 4px 12px #ccc;
        }
        h1 { color: #1d4ed8; }
        p { font-size: 17px; }
    </style>
</head>
<body>
<div class="container">
    <h1>Apache Backend Server</h1>
    <h2>Server: ${server_name}</h2>
    <h3>Role: ${role}</h3>

    <p><b>Hostname:</b> $HOSTNAME</p>
    <p><b>Instance ID:</b> $INSTANCE_ID</p>
    <p><b>Private IP:</b> $PRIVATE_IP</p>
    <p><b>Public IP:</b> $PUBLIC_IP</p>
    <p><b>Public DNS:</b> $PUBLIC_DNS</p>
    <p><b>Date:</b> $CURRENT_DATE</p>

    <h2>Status: Apache Running</h2>
</div>
</body>
</html>
EOF

# Enable and start Apache
systemctl enable httpd
systemctl start httpd
