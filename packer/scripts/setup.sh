#!/bin/bash

set -euxo pipefail

# Run as root
if [ "$EUID" -ne 0 ]; then
  exec sudo -E bash "$0" "$@"
fi

# Log output
exec > >(tee /var/log/packer-setup.log) 2>&1

# Update Ubuntu repositories
apt-get update

# Install required packages
apt-get install -y \
  ca-certificates \
  curl \
  unzip \
  iproute2 \
  debconf \
  libcrypt1 \
  libpcre2-8-0 \
  libssl3t64 \
  zlib1g \
  snapd

# Install AWS CLI v2 using official AWS installer
curl -fsSL \
  https://awscli.amazonaws.com/awscli-exe-linux-x86_64.zip \
  -o /tmp/awscliv2.zip

unzip -q /tmp/awscliv2.zip -d /tmp

/tmp/aws/install --update

# Verify AWS CLI
aws --version

# Ensure Snap is available
systemctl enable --now snapd.socket

# Install SSM Agent if missing
if ! snap list amazon-ssm-agent >/dev/null 2>&1; then
  snap install amazon-ssm-agent --classic
fi

# Start SSM Agent
snap start amazon-ssm-agent

# Verify SSM Agent
snap services amazon-ssm-agent

# Clean temporary installation files
rm -rf /tmp/aws /tmp/awscliv2.zip

# Clean package cache
apt-get clean
rm -rf /var/lib/apt/lists/*

echo "Packer image preparation completed successfully"
