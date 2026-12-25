#!/bin/bash

set -euxo pipefail

exec > >(tee /var/log/user-data.log | logger -t user-data -s 2>/dev/console) 2>&1

REGION="ap-southeast-2"
BUCKET="${bucket_name}"

# Verify AWS CLI is available
command -v aws

# Prepare temporary package directory
mkdir -p /tmp/nginx-packages

# Download Nginx packages from S3
aws s3 cp "s3://$${BUCKET}/nginx/nginx-common.deb" \
  /tmp/nginx-packages/nginx-common.deb --region "$REGION"

aws s3 cp "s3://$${BUCKET}/nginx/nginx.deb" \
  /tmp/nginx-packages/nginx.deb --region "$REGION"

# Install Nginx packages
apt-get install -y \
  /tmp/nginx-packages/nginx-common.deb \
  /tmp/nginx-packages/nginx.deb

# Create website directory
mkdir -p /var/www/html

# Download website from S3
aws s3 cp "s3://$${BUCKET}/nginx/index.html" \
  /var/www/html/index.html --region "$REGION"

# Retrieve EC2 metadata using IMDSv2
TOKEN=$(curl -fsS -X PUT \
  "http://169.254.169.254/latest/api/token" \
  -H "X-aws-ec2-metadata-token-ttl-seconds: 21600")

INSTANCE_ID=$(curl -fsS \
  -H "X-aws-ec2-metadata-token: $${TOKEN}" \
  http://169.254.169.254/latest/meta-data/instance-id)

AZ=$(curl -fsS \
  -H "X-aws-ec2-metadata-token: $${TOKEN}" \
  http://169.254.169.254/latest/meta-data/placement/availability-zone)

# Add instance identity to the website
cat >> /var/www/html/index.html <<EOF

<p><strong>Served by:</strong> $${INSTANCE_ID}</p>
<p><strong>Availability Zone:</strong> $${AZ}</p>
EOF

# Configure Nginx
cat > /etc/nginx/sites-available/default <<'NGINX'
server {
    listen 8080 default_server;
    listen [::]:8080 default_server;

    root /var/www/html;
    index index.html;

    location / {
        try_files $uri $uri/ =404;
    }

    location /health {
        default_type text/plain;
        return 200 "healthy\n";
    }
}
NGINX

# Enable and start Nginx
systemctl enable nginx
systemctl restart nginx

# Verify Nginx configuration and health endpoint
nginx -t
curl --fail http://127.0.0.1:8080/health
