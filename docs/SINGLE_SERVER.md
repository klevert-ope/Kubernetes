# Single Server Deployment Guide

Complete guide for deploying Kubernetes (k3s) on a single VPS server.

## Overview

Single server deployment is ideal for:
- Small to medium applications
- Development and staging environments
- Cost-effective production deployments
- Applications that don't require high availability

## Prerequisites

- VPS with Ubuntu 20.04+ / Debian 11+ / CentOS 8+
- Minimum 2GB RAM (4GB+ recommended)
- Minimum 2 CPU cores
- 20GB+ disk space
- Root or sudo access
- SSH access enabled

## Step 1: Prepare Your Server

### 1.1 Update System

```bash
# SSH into your server
ssh root@your-vps-ip

# Update system packages
apt-get update && apt-get upgrade -y  # Ubuntu/Debian
# OR
yum update -y  # CentOS/RHEL
```

### 1.2 Configure Firewall

```bash
# Ubuntu/Debian (ufw)
ufw allow 22/tcp    # SSH
ufw allow 6443/tcp   # Kubernetes API
ufw allow 10250/tcp  # Kubelet API
ufw allow 8472/udp   # Flannel VXLAN
ufw allow 51820/udp  # Flannel Wireguard
ufw allow 51821/udp  # Flannel Wireguard
ufw allow 80/tcp     # HTTP
ufw allow 443/tcp    # HTTPS
ufw enable

# CentOS/RHEL (firewalld)
firewall-cmd --permanent --add-port=6443/tcp
firewall-cmd --permanent --add-port=10250/tcp
firewall-cmd --permanent --add-port=8472/udp
firewall-cmd --permanent --add-port=51820-51821/udp
firewall-cmd --permanent --add-service=http
firewall-cmd --permanent --add-service=https
firewall-cmd --reload
```

## Step 2: Install k3s

### Option A: Using Installation Script (Recommended)

From your local machine:

```bash
# Copy script to server
scp scripts/install-k3s-single.sh root@your-vps-ip:/tmp/

# SSH into server
ssh root@your-vps-ip

# Run installation script
bash /tmp/install-k3s-single.sh
```

### Option B: Manual Installation

```bash
# SSH into server
ssh root@your-vps-ip

# Install k3s
curl -sfL https://get.k3s.io | sh -

# Enable k3s service
systemctl enable k3s
systemctl start k3s

# Check status
systemctl status k3s
```

## Step 3: Verify Installation

```bash
# Check k3s is running
systemctl status k3s

# Check kubectl access
export KUBECONFIG=/etc/rancher/k3s/k3s.yaml
kubectl cluster-info
kubectl get nodes

# You should see your server listed as a node
```

## Step 4: Configure kubectl Locally (Optional)

To manage your cluster from your local machine:

### 4.1 Copy kubeconfig

```bash
# From your local machine
mkdir -p ~/.kube
scp root@your-vps-ip:/etc/rancher/k3s/k3s.yaml ~/.kube/config

# Update server IP in config (if needed)
# Replace 127.0.0.1 with your VPS IP
sed -i 's/127.0.0.1/your-vps-ip/g' ~/.kube/config
```

### 4.2 Test Connection

```bash
# From your local machine
kubectl get nodes
kubectl cluster-info
```

## Step 5: Install Ingress Controller (if needed)

k3s comes with Traefik by default, but if you disabled it:

```bash
# Install Traefik
kubectl apply -f https://raw.githubusercontent.com/traefik/traefik/v2.9/docs/content/reference/dynamic-configuration/kubernetes-crd-definition-v1.yml
kubectl apply -f https://raw.githubusercontent.com/traefik/traefik/v2.9/docs/content/reference/dynamic-configuration/kubernetes-crd-rbac.yml

# Or install NGINX Ingress
kubectl apply -f https://raw.githubusercontent.com/kubernetes/ingress-nginx/controller-v1.8.1/deploy/static/provider/cloud/deploy.yaml
```

## Step 6: Deploy Your Application

### 6.1 Prepare Configuration Files

1. **Update deployment.yaml**
   ```yaml
   image: your-registry/your-app:latest
   ```

2. **Update configmap.yaml**
   ```yaml
   APP_NAME: "Your App Name"
   ```

3. **Update secret.yaml**
   ```bash
   # Encode your secrets
   echo -n 'your-password' | base64
   # Update secret.yaml with encoded value
   ```

4. **Update ingress.yaml**
   ```yaml
   host: yourdomain.com
   ```

### 6.2 Deploy Using Script

From your local machine:

```bash
# Set environment variables
export REMOTE_HOST="your-vps-ip"
export REMOTE_USER="root"

# Deploy
bash scripts/deploy.sh --host your-vps-ip
```

### 6.3 Deploy Manually

```bash
# SSH into server
ssh root@your-vps-ip

# Apply configurations
export KUBECONFIG=/etc/rancher/k3s/k3s.yaml
kubectl apply -f k8s/namespace.yaml
kubectl apply -f k8s/configmap.yaml
kubectl apply -f k8s/secret.yaml
kubectl apply -f k8s/deployment.yaml
kubectl apply -f k8s/service.yaml
kubectl apply -f k8s/ingress.yaml
```

## Step 7: Verify Deployment

```bash
# Check pods
kubectl get pods -n production

# Check services
kubectl get svc -n production

# Check ingress
kubectl get ingress -n production

# View pod logs
kubectl logs -f deployment/web-app -n production

# Check pod status
kubectl describe pod <pod-name> -n production
```

## Step 8: Access Your Application

### Via NodePort (if configured)

```bash
# Get NodePort
kubectl get svc -n production

# Access via http://your-vps-ip:30080
```

### Via Ingress

```bash
# Get ingress IP
kubectl get ingress -n production

# Access via http://yourdomain.com
# Make sure DNS points to your VPS IP
```

## Maintenance

### Updating k3s

```bash
# SSH into server
ssh root@your-vps-ip

# Update k3s
curl -sfL https://get.k3s.io | sh -

# Restart k3s
systemctl restart k3s
```

### Updating Application

```bash
# Update deployment.yaml with new image tag
# Then redeploy
bash scripts/deploy.sh --host your-vps-ip
```

### Viewing Logs

```bash
# Application logs
kubectl logs -f deployment/web-app -n production

# k3s logs
journalctl -u k3s -f

# System logs
journalctl -xe
```

### Backup

```bash
# Backup kubeconfig
cp /etc/rancher/k3s/k3s.yaml /backup/k3s.yaml

# Backup etcd (if using etcd backend)
# k3s uses SQLite by default, backup:
cp /var/lib/rancher/k3s/server/db/etcd /backup/etcd.db
```

## Troubleshooting

### k3s Not Starting

```bash
# Check status
systemctl status k3s

# View logs
journalctl -u k3s -f

# Check disk space
df -h

# Check memory
free -h
```

### Pods Not Starting

```bash
# Check pod events
kubectl describe pod <pod-name> -n production

# Check logs
kubectl logs <pod-name> -n production

# Check resource limits
kubectl top pods -n production
```

### Network Issues

```bash
# Check service endpoints
kubectl get endpoints -n production

# Test connectivity
kubectl run -it --rm debug --image=busybox --restart=Never -- nslookup web-app-service
```

## Performance Optimization

### Resource Allocation

Adjust resource requests/limits in `deployment.yaml` based on your application needs:

```yaml
resources:
  requests:
    memory: "512Mi"
    cpu: "500m"
  limits:
    memory: "1Gi"
    cpu: "1000m"
```

### Pod Replicas

Increase replicas for better availability:

```yaml
spec:
  replicas: 3
```

### Horizontal Pod Autoscaler

Enable auto-scaling with `hpa.yaml`:

```bash
kubectl apply -f k8s/hpa.yaml
```

## Security Considerations

1. **Change default kubeconfig permissions**
   ```bash
   chmod 600 /etc/rancher/k3s/k3s.yaml
   ```

2. **Use secrets for sensitive data**
   - Never commit secrets to git
   - Use Kubernetes Secrets
   - Rotate secrets regularly

3. **Enable TLS/SSL**
   - Configure TLS certificates in ingress
   - Use Let's Encrypt for free certificates

4. **Restrict access**
   - Use firewall rules
   - Implement NetworkPolicies
   - Use RBAC for access control

## Next Steps

- Set up monitoring and alerting
- Configure automated backups
- Implement CI/CD pipeline
- Review [PRODUCTION_CHECKLIST.md](./PRODUCTION_CHECKLIST.md)
- Consider multi-server setup for high availability (see [MULTI_SERVER.md](./MULTI_SERVER.md))
