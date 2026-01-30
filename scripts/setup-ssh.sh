#!/bin/bash

# SSH Key Setup Helper Script
# This script helps set up SSH keys for passwordless access to VPS servers

set -e

echo "=========================================="
echo "SSH Key Setup Helper"
echo "=========================================="

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

print_info() {
    echo -e "${GREEN}[INFO]${NC} $1"
}

print_warn() {
    echo -e "${YELLOW}[WARN]${NC} $1"
}

print_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

# Check if SSH key exists
SSH_KEY_PATH="$HOME/.ssh/id_rsa"
if [ ! -f "$SSH_KEY_PATH" ]; then
    print_info "SSH key not found. Generating new SSH key pair..."
    read -p "Enter email for SSH key (optional): " EMAIL
    if [ -z "$EMAIL" ]; then
        ssh-keygen -t rsa -b 4096 -f "$SSH_KEY_PATH" -N ""
    else
        ssh-keygen -t rsa -b 4096 -f "$SSH_KEY_PATH" -N "" -C "$EMAIL"
    fi
    print_info "SSH key generated at $SSH_KEY_PATH"
else
    print_info "SSH key found at $SSH_KEY_PATH"
fi

# Display public key
echo ""
print_info "Your public SSH key:"
echo "=========================================="
cat "$SSH_KEY_PATH.pub"
echo "=========================================="
echo ""

# Option to copy to remote server
read -p "Do you want to copy this key to a remote server? (y/N): " -n 1 -r
echo
if [[ $REPLY =~ ^[Yy]$ ]]; then
    read -p "Enter remote server IP or hostname: " REMOTE_HOST
    read -p "Enter remote username [root]: " REMOTE_USER
    REMOTE_USER=${REMOTE_USER:-root}
    
    print_info "Copying SSH key to $REMOTE_USER@$REMOTE_HOST..."
    ssh-copy-id -i "$SSH_KEY_PATH.pub" "$REMOTE_USER@$REMOTE_HOST" || {
        print_error "Failed to copy SSH key. You may need to:"
        echo "  1. Ensure SSH access is available"
        echo "  2. Manually copy the public key above to ~/.ssh/authorized_keys on the remote server"
    }
fi

print_info "SSH setup complete!"
echo ""
print_info "To test SSH connection:"
echo "  ssh $REMOTE_USER@$REMOTE_HOST"
echo ""
print_info "To use with deployment scripts, set:"
echo "  export REMOTE_HOST=\"$REMOTE_HOST\""
echo "  export REMOTE_USER=\"$REMOTE_USER\""
echo ""
