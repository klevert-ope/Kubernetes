#!/bin/bash

# k3s Worker Node Installation Script
# This script installs k3s worker node and joins it to an existing master

set -e  # Exit on error

echo "=========================================="
echo "k3s Worker Node Installation"
echo "=========================================="

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Function to print colored output
print_info() {
    echo -e "${GREEN}[INFO]${NC} $1"
}

print_warn() {
    echo -e "${YELLOW}[WARN]${NC} $1"
}

print_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

# Check if running as root
if [ "$EUID" -ne 0 ]; then 
    print_error "Please run as root (use sudo)"
    exit 1
fi

# Get worker node IP
WORKER_IP=$(hostname -I | awk '{print $1}')
print_info "Detected worker IP: $WORKER_IP"

# Prompt for master IP
if [ -z "$MASTER_IP" ]; then
    read -p "Enter master node IP: " MASTER_IP
    if [ -z "$MASTER_IP" ]; then
        print_error "Master IP is required"
        exit 1
    fi
fi

# Prompt for token
if [ -z "$K3S_TOKEN" ]; then
    read -p "Enter K3S token from master node: " K3S_TOKEN
    if [ -z "$K3S_TOKEN" ]; then
        print_error "K3S token is required"
        exit 1
    fi
fi

# Set K3S_URL
export K3S_URL="https://$MASTER_IP:6443"
export K3S_TOKEN

print_info "Master IP: $MASTER_IP"
print_info "Worker IP: $WORKER_IP"
print_info "K3S URL: $K3S_URL"

# Check if k3s is already installed
if command -v k3s &> /dev/null; then
    print_warn "k3s appears to be already installed"
    read -p "Do you want to reinstall? (y/N): " -n 1 -r
    echo
    if [[ ! $REPLY =~ ^[Yy]$ ]]; then
        print_info "Installation cancelled"
        exit 0
    fi
    print_info "Uninstalling existing k3s..."
    /usr/local/bin/k3s-agent-uninstall.sh || true
fi

# Update system packages
print_info "Updating system packages..."
if command -v apt-get &> /dev/null; then
    apt-get update -qq
    apt-get upgrade -y -qq
elif command -v yum &> /dev/null; then
    yum update -y -q
elif command -v dnf &> /dev/null; then
    dnf update -y -q
fi

# Install required dependencies
print_info "Installing required dependencies..."
if command -v apt-get &> /dev/null; then
    apt-get install -y -qq curl wget
elif command -v yum &> /dev/null; then
    yum install -y -q curl wget
elif command -v dnf &> /dev/null; then
    dnf install -y -q curl wget
fi

# Configure firewall
print_info "Configuring firewall..."
if command -v ufw &> /dev/null; then
    ufw allow 10250/tcp # Kubelet API
    ufw allow 8472/udp  # Flannel VXLAN
    ufw allow 51820/udp # Flannel Wireguard
    ufw allow 51821/udp # Flannel Wireguard
    ufw allow 30000:32767/tcp # NodePort services
    print_info "Firewall rules added"
fi

# Test connectivity to master
print_info "Testing connectivity to master node..."
if ! curl -k -s --connect-timeout 5 "$K3S_URL" > /dev/null 2>&1; then
    print_warn "Cannot reach master node at $K3S_URL"
    print_warn "Make sure:"
    echo "  1. Master node is running"
    echo "  2. Firewall allows port 6443"
    echo "  3. Network connectivity is available"
    read -p "Continue anyway? (y/N): " -n 1 -r
    echo
    if [[ ! $REPLY =~ ^[Yy]$ ]]; then
        exit 1
    fi
fi

# Install k3s as worker/agent
print_info "Installing k3s worker node..."
export INSTALL_K3S_SKIP_DOWNLOAD=false
export INSTALL_K3S_SKIP_ENABLE=false
export INSTALL_K3S_SKIP_START=false

curl -sfL https://get.k3s.io | sh -s - agent \
    --node-ip $WORKER_IP \
    --server $K3S_URL \
    --token $K3S_TOKEN

# Wait for k3s to be ready
print_info "Waiting for k3s worker to be ready..."
sleep 10

# Check k3s status
if systemctl is-active --quiet k3s-agent; then
    print_info "k3s worker is running successfully!"
else
    print_error "k3s worker failed to start. Check logs with: journalctl -u k3s-agent"
    exit 1
fi

# Display completion information
print_info "=========================================="
print_info "Worker Node Installation Complete!"
print_info "=========================================="
echo ""
print_info "Worker node has been joined to the cluster"
print_info "Worker IP: $WORKER_IP"
print_info "Master IP: $MASTER_IP"
echo ""
print_info "To verify from master node, run:"
echo "  kubectl get nodes"
echo ""
