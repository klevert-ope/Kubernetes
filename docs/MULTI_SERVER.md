# Multi-Server Deployment Guide

Complete guide for deploying Kubernetes (k3s) cluster across multiple VPS servers.

## Overview

Multi-server deployment provides:
- High availability
- Load distribution
- Better scalability
- Production-ready architecture

## Architecture

```
┌─────────────────┐
│  Master Node    │
│  (Control Plane)│
└────────┬────────┘
         │
    ┌────┴────┐
    │         │
┌───▼───┐ ┌──▼────┐
│Worker │ │Worker │
│Node 1 │ │Node 2 │
└───────┘ └───────┘
```

## Prerequisites

### Server Requirements

**Master Node:**
- Minimum 2GB RAM (4GB+ recommended)
- Minimum 2 CPU cores
- 20GB+ disk space
- Static IP address

**Worker Nodes:**
- Minimum 2GB RAM (4GB+ recommended)
- Minimum 2 CPU cores
- 20GB+ disk space

### Network Requirements

- All nodes must be able to communicate with each other
- Ports 6443, 10250, 8472, 51820-51821 open between nodes
- DNS resolution (optional but recommended)
- Firewall configured appropriately

## Step 1: Prepare All Servers

### 1.1 Update All Servers

On each server (master and workers):

```bash
# SSH into server
ssh root@server-ip

# Update system
apt-get update && apt-get upgrade -y  # Ubuntu/Debian
# OR
yum update -y  # CentOS/RHEL
```

### 1.2 Configure Hostnames (Optional but Recommended)

On master node:
```bash
hostnamectl set-hostname master-node
echo "127.0.0.1 master-node" >> /etc/hosts
```

On each worker node:
```bash
hostnamectl set-hostname worker-node-1  # Change for each worker
echo "127.0.0.1 worker-node-1" >> /etc/hosts
```

### 1.3 Configure Firewall

On master node:
```bash
# Allow required ports
ufw allow 22/tcp      # SSH
ufw allow 6443/tcp    # Kubernetes API
ufw allow 10250/tcp   # Kubelet API
ufw allow 8472/udp    # Flannel VXLAN
ufw allow 51820/udp   # Flannel Wireguard
ufw allow 51821/udp   # Flannel Wireguard
ufw allow 2379:2380/tcp # etcd (if using etcd)
ufw allow 30000:32767/tcp # NodePort services
ufw enable
```

On worker nodes:
```bash
# Allow required ports
ufw allow 22/tcp      # SSH
ufw allow 10250/tcp   # Kubelet API
ufw allow 8472/udp    # Flannel VXLAN
ufw allow 51820/udp   # Flannel Wireguard
ufw allow 51821/udp   # Flannel Wireguard
ufw allow 30000:32767/tcp # NodePort services
ufw enable
```

## Step 2: Install Master Node

### Option A: Using Installation Script (Recommended)

From your local machine:

```bash
# Copy script to master
scp scripts/install-k3s-master.sh root@master-ip:/tmp/

# SSH into master
ssh root@master-ip

# Run installation script
bash /tmp/install-k3s-master.sh
```

**Important:** Save the K3S_TOKEN displayed at the end!

### Option B: Manual Installation

```bash
# SSH into master node
ssh root@master-ip

# Get master IP
MASTER_IP=$(hostname -I | awk '{print $1}')

# Generate token
K3S_TOKEN=$(openssl rand -hex 32)

# Install k3s master
curl -sfL https://get.k3s.io | sh -s - server \
    --write-kubeconfig-mode 644 \
    --tls-san $MASTER_IP \
    --node-ip $MASTER_IP \
    --bind-address $MASTER_IP \
    --advertise-address $MASTER_IP \
    --token $K3S_TOKEN

# Save the token!
echo "K3S_TOKEN: $K3S_TOKEN" > /root/k3s-token.txt
```

### 2.1 Verify Master Installation

```bash
# Check k3s status
systemctl status k3s

# Check kubectl access
export KUBECONFIG=/etc/rancher/k3s/k3s.yaml
kubectl cluster-info
kubectl get nodes

# You should see only the master node initially
```

### 2.2 Get Token and Connection Info

```bash
# Get token (if using script, it was displayed)
cat /var/lib/rancher/k3s/server/node-token

# Or if saved manually
cat /root/k3s-token.txt
```

## Step 3: Install Worker Nodes

### Option A: Using Installation Script (Recommended)

From your local machine:

```bash
# Copy script to worker
scp scripts/install-k3s-worker.sh root@worker-ip:/tmp/

# SSH into worker
ssh root@worker-ip

# Set environment variables
export K3S_TOKEN="your-token-from-master"
export MASTER_IP="master-ip-address"

# Run installation script
bash /tmp/install-k3s-worker.sh
```

### Option B: Manual Installation

On each worker node:

```bash
# SSH into worker node
ssh root@worker-ip

# Set variables
export K3S_TOKEN="your-token-from-master"
export K3S_URL="https://master-ip:6443"
export WORKER_IP=$(hostname -I | awk '{print $1}')

# Install k3s worker
curl -sfL https://get.k3s.io | sh -s - agent \
    --node-ip $WORKER_IP \
    --server $K3S_URL \
    --token $K3S_TOKEN

# Check status
systemctl status k3s-agent
```

### 3.1 Verify Worker Nodes

On master node:

```bash
# Check all nodes
kubectl get nodes

# You should see master and all workers
# Example output:
# NAME           STATUS   ROLES                  AGE   VERSION
# master-node    Ready    control-plane,master   5m    v1.27.0+k3s1
# worker-node-1  Ready    <none>                 2m    v1.27.0+k3s1
# worker-node-2  Ready    <none>                 1m    v1.27.0+k3s1
```

## Step 4: Configure kubectl Locally

### 4.1 Copy kubeconfig

From your local machine:

```bash
# Copy kubeconfig from master
mkdir -p ~/.kube
scp root@master-ip:/etc/rancher/k3s/k3s.yaml ~/.kube/config

# Update server IP in config
sed -i 's/127.0.0.1/master-ip/g' ~/.kube/config
```

### 4.2 Test Connection

```bash
# From your local machine
kubectl get nodes
kubectl cluster-info

# You should see all nodes
```

## Step 5: Deploy Your Application

### 5.1 Prepare Configuration Files

Same as single-server setup:
1. Update `k8s/deployment.yaml` with your image
2. Update `k8s/configmap.yaml` with your config
3. Update `k8s/secret.yaml` with your secrets
4. Update `k8s/ingress.yaml` with your domain

### 5.2 Deploy Using Script

From your local machine:

```bash
# Deploy to master node (configs will be applied to cluster)
export REMOTE_HOST="master-ip"
export REMOTE_USER="root"
bash scripts/deploy.sh --host master-ip
```

### 5.3 Verify Deployment

```bash
# Check pods (should be distributed across nodes)
kubectl get pods -n production -o wide

# Check services
kubectl get svc -n production

# Check ingress
kubectl get ingress -n production
```

## Step 6: Load Balancing

### Using Service Load Balancing

Kubernetes automatically load balances traffic across pods on different nodes:

```yaml
# In service.yaml
spec:
  type: ClusterIP
  sessionAffinity: ClientIP  # Sticky sessions
```

### Using NodePort

Access via any node IP:

```yaml
# In service.yaml
spec:
  type: NodePort
  ports:
  - nodePort: 30080
```

Access: `http://any-node-ip:30080`

### Using Ingress

Configure ingress to route traffic:

```yaml
# In ingress.yaml
spec:
  rules:
  - host: yourdomain.com
```

## Step 7: High Availability (Optional)

### 7.1 Multiple Master Nodes

For true HA, set up multiple master nodes:

```bash
# On additional master nodes
curl -sfL https://get.k3s.io | sh -s - server \
    --token $K3S_TOKEN \
    --server https://first-master-ip:6443
```

### 7.2 External etcd (Optional)

For production HA, use external etcd:

```bash
# Install etcd cluster separately
# Then configure k3s to use it
curl -sfL https://get.k3s.io | sh -s - server \
    --datastore-endpoint="etcd-endpoint"
```

## Maintenance

### Adding Worker Nodes

```bash
# On new worker node
export K3S_TOKEN="your-token"
export K3S_URL="https://master-ip:6443"
curl -sfL https://get.k3s.io | sh -s - agent
```

### Removing Worker Nodes

```bash
# On worker node to remove
/usr/local/bin/k3s-agent-uninstall.sh

# On master node, verify removal
kubectl get nodes
```

### Updating Cluster

```bash
# Update master first
ssh root@master-ip
curl -sfL https://get.k3s.io | sh -
systemctl restart k3s

# Then update workers
ssh root@worker-ip
curl -sfL https://get.k3s.io | sh -
systemctl restart k3s-agent
```

### Draining Nodes

Before maintenance:

```bash
# Drain node (moves pods to other nodes)
kubectl drain worker-node-1 --ignore-daemonsets --delete-emptydir-data

# After maintenance, uncordon
kubectl uncordon worker-node-1
```

## Troubleshooting

### Worker Node Not Joining

```bash
# Check token
echo $K3S_TOKEN

# Check connectivity
curl -k https://master-ip:6443

# Check worker logs
journalctl -u k3s-agent -f

# Check master logs
journalctl -u k3s -f
```

### Pods Not Distributing

```bash
# Check node labels
kubectl get nodes --show-labels

# Check pod distribution
kubectl get pods -n production -o wide

# Check node resources
kubectl top nodes
```

### Network Issues

```bash
# Check flannel pods
kubectl get pods -n kube-system | grep flannel

# Check network policies
kubectl get networkpolicies

# Test connectivity between pods
kubectl run -it --rm debug --image=busybox --restart=Never -- nslookup web-app-service
```

## Performance Optimization

### Node Affinity

Control pod placement:

```yaml
# In deployment.yaml
spec:
  template:
    spec:
      affinity:
        nodeAffinity:
          requiredDuringSchedulingIgnoredDuringExecution:
            nodeSelectorTerms:
            - matchExpressions:
              - key: node-type
                operator: In
                values:
                - worker
```

### Pod Anti-Affinity

Distribute pods across nodes:

```yaml
spec:
  template:
    spec:
      affinity:
        podAntiAffinity:
          preferredDuringSchedulingIgnoredDuringExecution:
          - weight: 100
            podAffinityTerm:
              labelSelector:
                matchExpressions:
                - key: app
                  operator: In
                  values:
                  - web-app
              topologyKey: kubernetes.io/hostname
```

### Resource Management

Set appropriate resource requests/limits:

```yaml
resources:
  requests:
    memory: "512Mi"
    cpu: "500m"
  limits:
    memory: "1Gi"
    cpu: "1000m"
```

## Security Considerations

1. **Secure Token Storage**
   - Store tokens securely
   - Rotate tokens periodically
   - Use different tokens for different environments

2. **Network Policies**
   - Implement NetworkPolicies to restrict traffic
   - Isolate namespaces
   - Control ingress/egress

3. **RBAC**
   - Use service accounts with minimal permissions
   - Avoid cluster-admin for applications
   - Implement role-based access

4. **TLS/SSL**
   - Enable TLS for all communications
   - Use valid certificates
   - Rotate certificates regularly

## Monitoring Multi-Node Cluster

```bash
# Check node status
kubectl get nodes

# Check resource usage
kubectl top nodes
kubectl top pods -n production

# Check events
kubectl get events -n production --sort-by='.lastTimestamp'

# Check cluster info
kubectl cluster-info
```

## Next Steps

- Set up monitoring (Prometheus, Grafana)
- Configure centralized logging
- Implement backup strategy
- Set up CI/CD pipeline
- Review [PRODUCTION_CHECKLIST.md](./PRODUCTION_CHECKLIST.md)
