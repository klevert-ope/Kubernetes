# Kubernetes VPS Deployment Guide

Complete guide for deploying web applications to VPS servers using Kubernetes (k3s) via SSH.

## Table of Contents

1. [Prerequisites](#prerequisites)
2. [Quick Start](#quick-start)
3. [Single Server Deployment](#single-server-deployment)
4. [Multi-Server Deployment](#multi-server-deployment)
5. [Configuration](#configuration)
6. [Deployment Process](#deployment-process)
7. [Troubleshooting](#troubleshooting)
8. [Security Best Practices](#security-best-practices)

## Prerequisites

### Local Machine Requirements

- Linux/macOS/Windows with WSL or Git Bash
- SSH client installed
- kubectl (optional, for local management)
- Basic knowledge of Kubernetes concepts

### VPS Server Requirements

- Ubuntu 20.04+ / Debian 11+ / CentOS 8+ / RHEL 8+
- Minimum 2GB RAM (4GB+ recommended for production)
- Minimum 2 CPU cores (4+ recommended)
- 20GB+ disk space
- Root or sudo access
- SSH access enabled
- Ports 6443, 10250, 8472, 51820-51821 open (for k3s)

### Network Requirements

- Static IP address for master node (multi-server setup)
- DNS records configured (for domain-based access)
- Firewall configured to allow required ports

## Quick Start

### 1. Set Up SSH Access

```bash
# Generate SSH key if you don't have one
bash scripts/setup-ssh.sh

# Or manually
ssh-keygen -t rsa -b 4096
ssh-copy-id root@your-vps-ip
```

### 2. Install k3s (Single Server)

```bash
# Copy installation script to server
scp scripts/install-k3s-single.sh root@your-vps-ip:/tmp/

# SSH into server and run
ssh root@your-vps-ip
bash /tmp/install-k3s-single.sh
```

### 3. Configure Your Application

1. Update `k8s/deployment.yaml` with your Docker image
2. Update `k8s/configmap.yaml` with your application settings
3. Update `k8s/secret.yaml` with your secrets (base64 encoded)
4. Update `k8s/ingress.yaml` with your domain name

### 4. Deploy Application

```bash
# Set environment variables
export REMOTE_HOST="your-vps-ip"
export REMOTE_USER="root"

# Deploy
bash scripts/deploy.sh --host your-vps-ip
```

## Single Server Deployment

See [SINGLE_SERVER.md](./SINGLE_SERVER.md) for detailed single-server setup instructions.

### Advantages

- Simple setup and maintenance
- Lower resource requirements
- Suitable for small to medium applications
- Cost-effective for single-server deployments

### Limitations

- No high availability
- Single point of failure
- Limited scalability

## Multi-Server Deployment

See [MULTI_SERVER.md](./MULTI_SERVER.md) for detailed multi-server cluster setup.

### Advantages

- High availability
- Load distribution
- Better scalability
- Production-ready architecture

### Requirements

- Minimum 1 master node + 1 worker node
- Recommended: 3 master nodes (HA) + 2+ worker nodes
- Network connectivity between nodes
- Shared storage (optional, for stateful applications)

## Configuration

### Kubernetes Configuration Files

All configuration files are located in the `k8s/` directory:

- **namespace.yaml** - Namespace definitions
- **configmap.yaml** - Application configuration
- **secret.yaml** - Sensitive data (passwords, API keys)
- **deployment.yaml** - Application deployment specification
- **service.yaml** - Service definitions for networking
- **ingress.yaml** - Ingress rules for external access
- **hpa.yaml** - Horizontal Pod Autoscaler configuration
- **persistent-volume.yaml** - Storage configuration

### Customizing Configurations

#### 1. Update Docker Image

Edit `k8s/deployment.yaml`:

```yaml
spec:
  template:
    spec:
      containers:
      - name: web-app
        image: your-registry/your-app:tag  # Change this
```

#### 2. Set Resource Limits

Edit `k8s/deployment.yaml`:

```yaml
resources:
  requests:
    memory: "256Mi"
    cpu: "250m"
  limits:
    memory: "512Mi"
    cpu: "500m"
```

#### 3. Configure Environment Variables

Edit `k8s/configmap.yaml` for non-sensitive data:

```yaml
data:
  APP_NAME: "My Application"
  LOG_LEVEL: "info"
```

Edit `k8s/secret.yaml` for sensitive data:

```bash
# Encode secret value
echo -n 'your-secret-value' | base64

# Update secret.yaml with encoded value
```

#### 4. Configure Ingress

Edit `k8s/ingress.yaml`:

```yaml
spec:
  rules:
  - host: yourdomain.com  # Change this
    http:
      paths:
      - path: /
        pathType: Prefix
```

## Deployment Process

### Step-by-Step Deployment

1. **Prepare Configuration Files**
   ```bash
   # Review and customize all files in k8s/
   # Update secrets, configs, and image references
   ```

2. **Set Up SSH Access**
   ```bash
   bash scripts/setup-ssh.sh
   ```

3. **Install k3s on Server**
   ```bash
   # Single server
   bash scripts/install-k3s-single.sh
   
   # Or multi-server (see MULTI_SERVER.md)
   ```

4. **Deploy Application**
   ```bash
   export REMOTE_HOST="your-vps-ip"
   bash scripts/deploy.sh --host your-vps-ip
   ```

5. **Verify Deployment**
   ```bash
   ssh root@your-vps-ip
   kubectl get pods -n production
   kubectl get services -n production
   kubectl get ingress -n production
   ```

### Updating Application

1. Build new Docker image with updated tag
2. Update `k8s/deployment.yaml` with new image tag
3. Run deployment script again:
   ```bash
   bash scripts/deploy.sh --host your-vps-ip
   ```

Kubernetes will perform a rolling update automatically.

### Rolling Back

```bash
ssh root@your-vps-ip
kubectl rollout undo deployment/web-app -n production
```

## Troubleshooting

### Common Issues

#### 1. Pods Not Starting

```bash
# Check pod status
kubectl get pods -n production

# Check pod logs
kubectl logs <pod-name> -n production

# Describe pod for events
kubectl describe pod <pod-name> -n production
```

**Common causes:**
- Image pull errors (check image name/tag)
- Resource limits too low
- Health check failures
- Configuration errors

#### 2. Service Not Accessible

```bash
# Check service
kubectl get svc -n production

# Check endpoints
kubectl get endpoints -n production

# Test service from within cluster
kubectl run -it --rm debug --image=busybox --restart=Never -- nslookup web-app-service
```

#### 3. Ingress Not Working

```bash
# Check ingress
kubectl get ingress -n production

# Check ingress controller
kubectl get pods -n kube-system | grep traefik

# Check ingress logs
kubectl logs -n kube-system -l app.kubernetes.io/name=traefik
```

#### 4. SSH Connection Issues

- Verify SSH key is copied: `ssh-copy-id user@host`
- Check firewall: `ufw status`
- Verify SSH service: `systemctl status ssh`

#### 5. k3s Installation Issues

```bash
# Check k3s status
systemctl status k3s

# View k3s logs
journalctl -u k3s -f

# Check k3s configuration
cat /etc/rancher/k3s/k3s.yaml
```

### Getting Help

- Check k3s logs: `journalctl -u k3s -f`
- Check Kubernetes events: `kubectl get events -n production --sort-by='.lastTimestamp'`
- Review application logs: `kubectl logs -f deployment/web-app -n production`

## Security Best Practices

### 1. Secrets Management

- Never commit secrets to version control
- Use Kubernetes Secrets for sensitive data
- Rotate secrets regularly
- Use external secret management (HashiCorp Vault, AWS Secrets Manager) for production

### 2. Network Security

- Use NetworkPolicies to restrict pod-to-pod communication
- Enable TLS/SSL for ingress
- Use firewall rules to restrict access
- Limit NodePort range exposure

### 3. RBAC (Role-Based Access Control)

- Create service accounts with minimal permissions
- Use RBAC to restrict access to resources
- Avoid using default service accounts

### 4. Image Security

- Use trusted base images
- Scan images for vulnerabilities
- Use private registries for production images
- Implement image signing

### 5. Resource Limits

- Always set resource requests and limits
- Prevent resource exhaustion attacks
- Monitor resource usage

### 6. Regular Updates

- Keep k3s updated
- Update base images regularly
- Apply security patches promptly

## Next Steps

- Set up monitoring (Prometheus, Grafana)
- Configure logging (ELK stack, Loki)
- Implement CI/CD pipeline
- Set up backup and disaster recovery
- Review [PRODUCTION_CHECKLIST.md](./PRODUCTION_CHECKLIST.md)

## Additional Resources

- [k3s Documentation](https://docs.k3s.io/)
- [Kubernetes Documentation](https://kubernetes.io/docs/)
- [Kubernetes Best Practices](https://kubernetes.io/docs/concepts/security/best-practices/)
