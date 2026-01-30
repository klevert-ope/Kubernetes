#!/bin/bash

# k3s Master Node Installation Script
# This script installs k3s master node for multi-server cluster setup

set -e  # Exit on error

echo "=========================================="
echo "k3s Master Node Installation"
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

# Get master node IP
MASTER_IP=$(hostname -I | awk '{print $1}')
print_info "Detected master IP: $MASTER_IP"

# Prompt for custom IP if needed
read -p "Enter master node IP [$MASTER_IP]: " CUSTOM_IP
MASTER_IP=${CUSTOM_IP:-$MASTER_IP}

# Generate token for worker nodes (or use provided)
if [ -z "$K3S_TOKEN" ]; then
    K3S_TOKEN=$(openssl rand -hex 32)
    print_info "Generated K3S_TOKEN: $K3S_TOKEN"
    print_warn "Save this token! You'll need it for worker nodes."
else
    print_info "Using provided K3S_TOKEN"
fi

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
    /usr/local/bin/k3s-uninstall.sh || true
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
    apt-get install -y -qq curl wget openssl
elif command -v yum &> /dev/null; then
    yum install -y -q curl wget openssl
elif command -v dnf &> /dev/null; then
    dnf install -y -q curl wget openssl
fi

# Configure firewall
print_info "Configuring firewall..."
if command -v ufw &> /dev/null; then
    ufw allow 6443/tcp  # Kubernetes API
    ufw allow 10250/tcp # Kubelet API
    ufw allow 8472/udp  # Flannel VXLAN
    ufw allow 51820/udp # Flannel Wireguard
    ufw allow 51821/udp # Flannel Wireguard
    ufw allow 2379:2380/tcp # etcd client/server
    ufw allow 30000:32767/tcp # NodePort services
    print_info "Firewall rules added"
fi

# Install k3s as master
print_info "Installing k3s master node..."
export INSTALL_K3S_SKIP_DOWNLOAD=false
export INSTALL_K3S_SKIP_ENABLE=false
export INSTALL_K3S_SKIP_START=false

curl -sfL https://get.k3s.io | sh -s - server \
    --write-kubeconfig-mode 644 \
    --tls-san $MASTER_IP \
    --node-ip $MASTER_IP \
    --bind-address $MASTER_IP \
    --advertise-address $MASTER_IP \
    --token $K3S_TOKEN \
    --disable traefik \
    --disable servicelb

# Wait for k3s to be ready
print_info "Waiting for k3s master to be ready..."
sleep 15

# Check k3s status
if systemctl is-active --quiet k3s; then
    print_info "k3s master is running successfully!"
else
    print_error "k3s master failed to start. Check logs with: journalctl -u k3s"
    exit 1
fi

# Install kubectl if not present
if ! command -v kubectl &> /dev/null; then
    print_info "Installing kubectl..."
    KUBECTL_VERSION=$(curl -s https://storage.googleapis.com/kubernetes-release/release/stable.txt)
    curl -LO "https://storage.googleapis.com/kubernetes-release/release/${KUBECTL_VERSION}/bin/linux/amd64/kubectl"
    chmod +x kubectl
    mv kubectl /usr/local/bin/
fi

# Set up kubeconfig
export KUBECONFIG=/etc/rancher/k3s/k3s.yaml
mkdir -p ~/.kube
cp /etc/rancher/k3s/k3s.yaml ~/.kube/config
chmod 600 ~/.kube/config

# Verify installation
print_info "Verifying master node..."
kubectl cluster-info
kubectl get nodes

# Display connection information
print_info "=========================================="
print_info "Master Node Installation Complete!"
print_info "=========================================="
echo ""
print_info "Master Node IP: $MASTER_IP"
print_info "K3S Token: $K3S_TOKEN"
echo ""
print_warn "IMPORTANT: Save the K3S_TOKEN above!"
echo "You'll need it to join worker nodes."
echo ""
print_info "To join worker nodes, run on each worker:"
echo "  export K3S_TOKEN=\"$K3S_TOKEN\""
echo "  export K3S_URL=\"https://$MASTER_IP:6443\""
echo "  curl -sfL https://get.k3s.io | sh -s - agent"
echo ""
print_info "Kubeconfig location: /etc/rancher/k3s/k3s.yaml"
echo ""
