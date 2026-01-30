#!/bin/bash

# k3s Single Server Installation Script
# This script installs k3s on a single VPS server for production use

set -e  # Exit on error

echo "=========================================="
echo "k3s Single Server Installation"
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
else
    print_warn "Could not detect package manager. Skipping system update."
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

# Configure firewall (if ufw is available)
if command -v ufw &> /dev/null; then
    print_info "Configuring firewall..."
    ufw allow 6443/tcp  # Kubernetes API
    ufw allow 10250/tcp # Kubelet API
    ufw allow 8472/udp  # Flannel VXLAN
    ufw allow 51820/udp # Flannel Wireguard
    ufw allow 51821/udp # Flannel Wireguard
    print_info "Firewall rules added (if ufw is active)"
fi

# Install k3s
print_info "Installing k3s..."
export INSTALL_K3S_SKIP_DOWNLOAD=false
export INSTALL_K3S_SKIP_ENABLE=false
export INSTALL_K3S_SKIP_START=false

# Production-ready k3s installation with:
# - Disable traefik (if you want to use custom ingress)
# - Enable metrics-server for HPA
# - Set proper data directory
curl -sfL https://get.k3s.io | sh -s - \
    --write-kubeconfig-mode 644 \
    --tls-san $(hostname -I | awk '{print $1}') \
    --node-ip $(hostname -I | awk '{print $1}') \
    --disable traefik \
    --disable servicelb

# Wait for k3s to be ready
print_info "Waiting for k3s to be ready..."
sleep 10

# Check k3s status
if systemctl is-active --quiet k3s; then
    print_info "k3s is running successfully!"
else
    print_error "k3s failed to start. Check logs with: journalctl -u k3s"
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
print_info "Verifying installation..."
kubectl cluster-info
kubectl get nodes

# Install metrics-server for HPA (if not already included)
print_info "Checking metrics-server..."
if ! kubectl get deployment metrics-server -n kube-system &> /dev/null; then
    print_info "Metrics-server not found. k3s should include it, but checking..."
    kubectl get pods -n kube-system | grep metrics-server || print_warn "Metrics-server may need manual installation"
fi

# Display connection information
print_info "=========================================="
print_info "Installation Complete!"
print_info "=========================================="
echo ""
print_info "k3s is installed and running"
print_info "Kubeconfig location: /etc/rancher/k3s/k3s.yaml"
print_info "To use kubectl from this server:"
echo "  export KUBECONFIG=/etc/rancher/k3s/k3s.yaml"
echo ""
print_info "To use kubectl from remote machine:"
echo "  1. Copy /etc/rancher/k3s/k3s.yaml to your local machine"
echo "  2. Update the server IP in the config file"
echo "  3. export KUBECONFIG=/path/to/k3s.yaml"
echo ""
print_info "Next steps:"
echo "  1. Review and customize k8s/*.yaml files"
echo "  2. Create secrets: kubectl create -f k8s/secret.yaml"
echo "  3. Deploy application: kubectl apply -f k8s/"
echo ""
