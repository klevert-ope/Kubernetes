#!/bin/bash

# Kubernetes Deployment Script
# Deploys Kubernetes configurations to remote VPS via SSH

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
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

print_step() {
    echo -e "${BLUE}[STEP]${NC} $1"
}

# Configuration
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
K8S_DIR="$PROJECT_ROOT/k8s"

# Default values (can be overridden by environment variables)
REMOTE_HOST="${REMOTE_HOST:-}"
REMOTE_USER="${REMOTE_USER:-root}"
REMOTE_K8S_DIR="${REMOTE_K8S_DIR:-/tmp/k8s-configs}"
KUBECONFIG_PATH="${KUBECONFIG_PATH:-/etc/rancher/k3s/k3s.yaml}"

# Parse command line arguments
DEPLOY_MODE="apply"  # apply, delete, or dry-run
NAMESPACE="production"

while [[ $# -gt 0 ]]; do
    case $1 in
        --host)
            REMOTE_HOST="$2"
            shift 2
            ;;
        --user)
            REMOTE_USER="$2"
            shift 2
            ;;
        --namespace)
            NAMESPACE="$2"
            shift 2
            ;;
        --delete)
            DEPLOY_MODE="delete"
            shift
            ;;
        --dry-run)
            DEPLOY_MODE="dry-run"
            shift
            ;;
        --help)
            echo "Usage: $0 [OPTIONS]"
            echo ""
            echo "Options:"
            echo "  --host HOST          Remote VPS hostname or IP (required)"
            echo "  --user USER          Remote SSH user (default: root)"
            echo "  --namespace NS       Kubernetes namespace (default: production)"
            echo "  --delete             Delete resources instead of applying"
            echo "  --dry-run            Show what would be deployed without applying"
            echo "  --help               Show this help message"
            echo ""
            echo "Environment variables:"
            echo "  REMOTE_HOST          Remote VPS hostname or IP"
            echo "  REMOTE_USER          Remote SSH user"
            echo "  KUBECONFIG_PATH      Path to kubeconfig on remote (default: /etc/rancher/k3s/k3s.yaml)"
            exit 0
            ;;
        *)
            print_error "Unknown option: $1"
            echo "Use --help for usage information"
            exit 1
            ;;
    esac
done

# Validate required parameters
if [ -z "$REMOTE_HOST" ]; then
    print_error "Remote host is required. Use --host or set REMOTE_HOST environment variable"
    exit 1
fi

# Check if k8s directory exists
if [ ! -d "$K8S_DIR" ]; then
    print_error "Kubernetes config directory not found: $K8S_DIR"
    exit 1
fi

print_info "=========================================="
print_info "Kubernetes Deployment Script"
print_info "=========================================="
echo ""
print_info "Remote Host: $REMOTE_HOST"
print_info "Remote User: $REMOTE_USER"
print_info "Namespace: $NAMESPACE"
print_info "Mode: $DEPLOY_MODE"
echo ""

# Test SSH connection
print_step "Testing SSH connection..."
if ! ssh -o ConnectTimeout=5 -o BatchMode=yes "$REMOTE_USER@$REMOTE_HOST" exit 2>/dev/null; then
    print_error "Cannot connect to $REMOTE_USER@$REMOTE_HOST"
    print_error "Make sure:"
    echo "  1. SSH key is set up (run scripts/setup-ssh.sh)"
    echo "  2. Server is accessible"
    echo "  3. User has SSH access"
    exit 1
fi
print_info "SSH connection successful"

# Check if kubectl is available on remote
print_step "Checking kubectl on remote server..."
if ! ssh "$REMOTE_USER@$REMOTE_HOST" "command -v kubectl" > /dev/null 2>&1; then
    print_error "kubectl not found on remote server"
    print_error "Please install k3s first using scripts/install-k3s-single.sh or install-k3s-master.sh"
    exit 1
fi
print_info "kubectl found on remote server"

# Create remote directory
print_step "Creating remote directory..."
ssh "$REMOTE_USER@$REMOTE_HOST" "mkdir -p $REMOTE_K8S_DIR"
print_info "Remote directory created: $REMOTE_K8S_DIR"

# Copy k8s files to remote
print_step "Copying Kubernetes configuration files..."
rsync -avz --exclude='*.md' "$K8S_DIR/" "$REMOTE_USER@$REMOTE_HOST:$REMOTE_K8S_DIR/" || {
    print_warn "rsync not available, using scp instead..."
    scp -r "$K8S_DIR"/* "$REMOTE_USER@$REMOTE_HOST:$REMOTE_K8S_DIR/"
}
print_info "Configuration files copied"

# Deploy resources
print_step "Deploying Kubernetes resources..."

if [ "$DEPLOY_MODE" = "dry-run" ]; then
    print_info "Dry-run mode: Showing what would be deployed..."
    ssh "$REMOTE_USER@$REMOTE_HOST" "export KUBECONFIG=$KUBECONFIG_PATH && kubectl apply --dry-run=client -f $REMOTE_K8S_DIR/ -n $NAMESPACE"
elif [ "$DEPLOY_MODE" = "delete" ]; then
    print_warn "Deleting resources..."
    read -p "Are you sure you want to delete all resources? (y/N): " -n 1 -r
    echo
    if [[ $REPLY =~ ^[Yy]$ ]]; then
        ssh "$REMOTE_USER@$REMOTE_HOST" "export KUBECONFIG=$KUBECONFIG_PATH && kubectl delete -f $REMOTE_K8S_DIR/ -n $NAMESPACE --ignore-not-found=true"
        print_info "Resources deleted"
    else
        print_info "Deletion cancelled"
    fi
else
    # Apply resources in order
    print_info "Applying resources..."
    
    # 1. Create namespace first
    if ssh "$REMOTE_USER@$REMOTE_HOST" "test -f $REMOTE_K8S_DIR/namespace.yaml"; then
        print_info "Creating namespace..."
        ssh "$REMOTE_USER@$REMOTE_HOST" "export KUBECONFIG=$KUBECONFIG_PATH && kubectl apply -f $REMOTE_K8S_DIR/namespace.yaml"
    fi
    
    # 2. Create ConfigMap and Secrets
    if ssh "$REMOTE_USER@$REMOTE_HOST" "test -f $REMOTE_K8S_DIR/configmap.yaml"; then
        print_info "Creating ConfigMap..."
        ssh "$REMOTE_USER@$REMOTE_HOST" "export KUBECONFIG=$KUBECONFIG_PATH && kubectl apply -f $REMOTE_K8S_DIR/configmap.yaml"
    fi
    
    if ssh "$REMOTE_USER@$REMOTE_HOST" "test -f $REMOTE_K8S_DIR/secret.yaml"; then
        print_warn "Secret file found. Make sure to update it with your actual secrets before applying!"
        read -p "Have you updated the secrets? (y/N): " -n 1 -r
        echo
        if [[ $REPLY =~ ^[Yy]$ ]]; then
            print_info "Creating Secrets..."
            ssh "$REMOTE_USER@$REMOTE_HOST" "export KUBECONFIG=$KUBECONFIG_PATH && kubectl apply -f $REMOTE_K8S_DIR/secret.yaml"
        else
            print_warn "Skipping secrets. Update k8s/secret.yaml and re-run deployment."
        fi
    fi
    
    # 3. Create PersistentVolumeClaim
    if ssh "$REMOTE_USER@$REMOTE_HOST" "test -f $REMOTE_K8S_DIR/persistent-volume.yaml"; then
        print_info "Creating PersistentVolumeClaim..."
        ssh "$REMOTE_USER@$REMOTE_HOST" "export KUBECONFIG=$KUBECONFIG_PATH && kubectl apply -f $REMOTE_K8S_DIR/persistent-volume.yaml"
    fi
    
    # 4. Create Deployment
    if ssh "$REMOTE_USER@$REMOTE_HOST" "test -f $REMOTE_K8S_DIR/deployment.yaml"; then
        print_info "Creating Deployment..."
        ssh "$REMOTE_USER@$REMOTE_HOST" "export KUBECONFIG=$KUBECONFIG_PATH && kubectl apply -f $REMOTE_K8S_DIR/deployment.yaml"
    fi
    
    # 5. Create Service
    if ssh "$REMOTE_USER@$REMOTE_HOST" "test -f $REMOTE_K8S_DIR/service.yaml"; then
        print_info "Creating Service..."
        ssh "$REMOTE_USER@$REMOTE_HOST" "export KUBECONFIG=$KUBECONFIG_PATH && kubectl apply -f $REMOTE_K8S_DIR/service.yaml"
    fi
    
    # 6. Create Ingress
    if ssh "$REMOTE_USER@$REMOTE_HOST" "test -f $REMOTE_K8S_DIR/ingress.yaml"; then
        print_info "Creating Ingress..."
        ssh "$REMOTE_USER@$REMOTE_HOST" "export KUBECONFIG=$KUBECONFIG_PATH && kubectl apply -f $REMOTE_K8S_DIR/ingress.yaml"
    fi
    
    # 7. Create HPA
    if ssh "$REMOTE_USER@$REMOTE_HOST" "test -f $REMOTE_K8S_DIR/hpa.yaml"; then
        print_info "Creating HorizontalPodAutoscaler..."
        ssh "$REMOTE_USER@$REMOTE_HOST" "export KUBECONFIG=$KUBECONFIG_PATH && kubectl apply -f $REMOTE_K8S_DIR/hpa.yaml"
    fi
    
    print_info "Deployment complete!"
    
    # Show status
    print_step "Checking deployment status..."
    ssh "$REMOTE_USER@$REMOTE_HOST" "export KUBECONFIG=$KUBECONFIG_PATH && kubectl get pods -n $NAMESPACE"
    echo ""
    ssh "$REMOTE_USER@$REMOTE_HOST" "export KUBECONFIG=$KUBECONFIG_PATH && kubectl get services -n $NAMESPACE"
    echo ""
    ssh "$REMOTE_USER@$REMOTE_HOST" "export KUBECONFIG=$KUBECONFIG_PATH && kubectl get ingress -n $NAMESPACE"
fi

print_info "=========================================="
print_info "Deployment script completed"
print_info "=========================================="
