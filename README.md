# Kubernetes VPS Deployment Guide

Complete guide and configuration files for deploying web applications to VPS servers using Kubernetes (k3s) via SSH.

## Overview

This repository provides:
- Production-ready Kubernetes YAML configurations
- Automated installation scripts for k3s (single-server and multi-server)
- SSH-based deployment scripts for remote VPS deployment
- Comprehensive documentation and guides
- Example web application for demonstration

## Quick Start

### 1. Set Up SSH Access

```bash
bash scripts/setup-ssh.sh
```

### 2. Install k3s (Single Server)

```bash
# Copy script to server
scp scripts/install-k3s-single.sh root@your-vps-ip:/tmp/

# SSH and install
ssh root@your-vps-ip
bash /tmp/install-k3s-single.sh
```

### 3. Configure Your Application

1. Update `k8s/deployment.yaml` with your Docker image
2. Update `k8s/configmap.yaml` with your settings
3. Update `k8s/secret.yaml` with your secrets (base64 encoded)
4. Update `k8s/ingress.yaml` with your domain

### 4. Deploy

```bash
export REMOTE_HOST="your-vps-ip"
bash scripts/deploy.sh --host your-vps-ip
```

## Project Structure

```
kubernetes/
├── k8s/                      # Kubernetes configuration files
│   ├── namespace.yaml        # Namespace definitions
│   ├── configmap.yaml        # Application configuration
│   ├── secret.yaml          # Secrets template
│   ├── deployment.yaml      # Application deployment
│   ├── service.yaml         # Service definitions
│   ├── ingress.yaml         # Ingress configuration
│   ├── hpa.yaml             # Horizontal Pod Autoscaler
│   └── persistent-volume.yaml # Storage configuration
├── scripts/                  # Deployment scripts
│   ├── install-k3s-single.sh   # Single-server k3s installer
│   ├── install-k3s-master.sh   # Master node installer
│   ├── install-k3s-worker.sh   # Worker node installer
│   ├── deploy.sh            # SSH-based deployment script
│   └── setup-ssh.sh         # SSH key setup helper
├── docs/                    # Documentation
│   ├── DEPLOYMENT_GUIDE.md  # Complete deployment guide
│   ├── SINGLE_SERVER.md     # Single-server setup guide
│   ├── MULTI_SERVER.md      # Multi-server cluster guide
│   └── PRODUCTION_CHECKLIST.md # Production readiness checklist
├── example-app/             # Example web application
│   ├── app.js              # Node.js application
│   ├── Dockerfile          # Docker image definition
│   └── package.json        # Node.js dependencies
└── README.md               # This file
```

## Features

### Single Server Deployment
- Lightweight k3s installation
- Simple setup and maintenance
- Suitable for small to medium applications
- Cost-effective solution

### Multi-Server Deployment
- High availability cluster
- Load distribution across nodes
- Better scalability
- Production-ready architecture

### Production Features
- Resource limits and requests
- Health checks (liveness/readiness probes)
- Auto-scaling (HPA)
- Persistent storage support
- Secrets management
- Ingress with SSL/TLS support
- Rolling updates

## Prerequisites

### Local Machine
- Linux/macOS/Windows with WSL or Git Bash
- SSH client installed
- Basic knowledge of Kubernetes

### VPS Server
- Ubuntu 20.04+ / Debian 11+ / CentOS 8+ / RHEL 8+
- Minimum 2GB RAM (4GB+ recommended)
- Minimum 2 CPU cores
- 20GB+ disk space
- Root or sudo access
- SSH access enabled

## Installation Options

### Single Server Setup

See [docs/SINGLE_SERVER.md](docs/SINGLE_SERVER.md) for detailed instructions.

```bash
# Quick install
scp scripts/install-k3s-single.sh root@your-vps-ip:/tmp/
ssh root@your-vps-ip "bash /tmp/install-k3s-single.sh"
```

### Multi-Server Setup

See [docs/MULTI_SERVER.md](docs/MULTI_SERVER.md) for detailed instructions.

```bash
# Install master node
scp scripts/install-k3s-master.sh root@master-ip:/tmp/
ssh root@master-ip "bash /tmp/install-k3s-master.sh"

# Install worker nodes (on each worker)
export K3S_TOKEN="token-from-master"
export MASTER_IP="master-ip"
scp scripts/install-k3s-worker.sh root@worker-ip:/tmp/
ssh root@worker-ip "bash /tmp/install-k3s-worker.sh"
```

## Configuration

### Kubernetes Configurations

All configuration files are in the `k8s/` directory. Key files:

- **deployment.yaml** - Main application deployment with replicas, resources, health checks
- **service.yaml** - Service definitions (ClusterIP, NodePort, LoadBalancer)
- **ingress.yaml** - Ingress rules for external access
- **configmap.yaml** - Application configuration (non-sensitive)
- **secret.yaml** - Secrets template (sensitive data)
- **hpa.yaml** - Auto-scaling configuration
- **persistent-volume.yaml** - Storage configuration

### Customizing Configurations

1. **Update Docker Image**
   ```yaml
   # In k8s/deployment.yaml
   image: your-registry/your-app:tag
   ```

2. **Set Resource Limits**
   ```yaml
   # In k8s/deployment.yaml
   resources:
     requests:
       memory: "256Mi"
       cpu: "250m"
     limits:
       memory: "512Mi"
       cpu: "500m"
   ```

3. **Configure Environment Variables**
   ```yaml
   # In k8s/configmap.yaml (non-sensitive)
   APP_NAME: "My Application"
   
   # In k8s/secret.yaml (sensitive - base64 encoded)
   DB_PASSWORD: <base64-encoded-value>
   ```

4. **Set Up Ingress**
   ```yaml
   # In k8s/ingress.yaml
   host: yourdomain.com
   ```

## Deployment

### Using Deployment Script

```bash
# Set environment variables
export REMOTE_HOST="your-vps-ip"
export REMOTE_USER="root"

# Deploy
bash scripts/deploy.sh --host your-vps-ip

# Or with options
bash scripts/deploy.sh --host your-vps-ip --namespace production
```

### Manual Deployment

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

### Verify Deployment

```bash
# Check pods
kubectl get pods -n production

# Check services
kubectl get svc -n production

# Check ingress
kubectl get ingress -n production

# View logs
kubectl logs -f deployment/web-app -n production
```

## Example Application

The `example-app/` directory contains a simple Node.js application demonstrating:
- Health check endpoints
- Environment variable configuration
- Graceful shutdown
- Docker best practices

See [example-app/README.md](example-app/README.md) for details.

## Documentation

- **[DEPLOYMENT_GUIDE.md](docs/DEPLOYMENT_GUIDE.md)** - Complete deployment guide
- **[SINGLE_SERVER.md](docs/SINGLE_SERVER.md)** - Single-server setup walkthrough
- **[MULTI_SERVER.md](docs/MULTI_SERVER.md)** - Multi-server cluster setup
- **[PRODUCTION_CHECKLIST.md](docs/PRODUCTION_CHECKLIST.md)** - Production readiness checklist

## Common Tasks

### Update Application

```bash
# 1. Build new Docker image
docker build -t your-registry/app:v2.0.0 .

# 2. Push to registry
docker push your-registry/app:v2.0.0

# 3. Update k8s/deployment.yaml with new image tag

# 4. Redeploy
bash scripts/deploy.sh --host your-vps-ip
```

### Scale Application

```bash
# Scale manually
kubectl scale deployment/web-app --replicas=5 -n production

# Or update k8s/deployment.yaml and redeploy
```

### View Logs

```bash
# Application logs
kubectl logs -f deployment/web-app -n production

# Specific pod logs
kubectl logs <pod-name> -n production

# k3s logs
ssh root@your-vps-ip
journalctl -u k3s -f
```

### Rollback Deployment

```bash
# Rollback to previous version
kubectl rollout undo deployment/web-app -n production

# Rollback to specific revision
kubectl rollout undo deployment/web-app --to-revision=2 -n production
```

## Troubleshooting

### Pods Not Starting

```bash
# Check pod status
kubectl get pods -n production

# Describe pod for events
kubectl describe pod <pod-name> -n production

# Check logs
kubectl logs <pod-name> -n production
```

### Service Not Accessible

```bash
# Check service
kubectl get svc -n production

# Check endpoints
kubectl get endpoints -n production

# Test from within cluster
kubectl run -it --rm debug --image=busybox --restart=Never -- nslookup web-app-service
```

### Ingress Issues

```bash
# Check ingress
kubectl get ingress -n production

# Check ingress controller
kubectl get pods -n kube-system | grep traefik

# Check ingress logs
kubectl logs -n kube-system -l app.kubernetes.io/name=traefik
```

See [docs/DEPLOYMENT_GUIDE.md](docs/DEPLOYMENT_GUIDE.md#troubleshooting) for more troubleshooting tips.

## Security Best Practices

1. **Secrets Management**
   - Never commit secrets to version control
   - Use Kubernetes Secrets for sensitive data
   - Rotate secrets regularly

2. **Network Security**
   - Use NetworkPolicies to restrict traffic
   - Enable TLS/SSL for ingress
   - Configure firewall rules

3. **Access Control**
   - Use RBAC with least privilege
   - Create service accounts with minimal permissions
   - Secure kubeconfig files (chmod 600)

4. **Container Security**
   - Use non-root users in containers
   - Scan images for vulnerabilities
   - Use trusted base images

See [docs/PRODUCTION_CHECKLIST.md](docs/PRODUCTION_CHECKLIST.md) for complete security checklist.

## Contributing

Feel free to submit issues and enhancement requests!

## License

MIT License - feel free to use this for your projects.

## Resources

- [k3s Documentation](https://docs.k3s.io/)
- [Kubernetes Documentation](https://kubernetes.io/docs/)
- [Kubernetes Best Practices](https://kubernetes.io/docs/concepts/security/best-practices/)

## Support

For issues and questions:
1. Check the [documentation](docs/)
2. Review [troubleshooting guide](docs/DEPLOYMENT_GUIDE.md#troubleshooting)
3. Check k3s and Kubernetes official documentation

---

**Happy Deploying! 🚀**
