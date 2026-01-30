# Production Readiness Checklist

Use this checklist to ensure your Kubernetes deployment is production-ready.

## Infrastructure

### Server Configuration
- [ ] Servers meet minimum requirements (4GB+ RAM, 2+ CPU cores)
- [ ] Sufficient disk space (50GB+ recommended)
- [ ] Static IP addresses configured
- [ ] Hostnames configured properly
- [ ] NTP/time synchronization enabled
- [ ] SSH key-based authentication enabled
- [ ] Password authentication disabled (SSH)

### Network Configuration
- [ ] Firewall rules configured correctly
- [ ] Required ports open (6443, 10250, 8472, 51820-51821)
- [ ] DNS records configured (if using domain names)
- [ ] Network connectivity tested between nodes
- [ ] Load balancer configured (if using external LB)
- [ ] SSL/TLS certificates obtained and configured

### High Availability
- [ ] Multiple worker nodes configured (minimum 2)
- [ ] Master node redundancy (optional but recommended)
- [ ] Pod replicas set to 3+ for critical services
- [ ] Pod anti-affinity configured for distribution
- [ ] Health checks (liveness/readiness probes) configured

## Kubernetes Configuration

### Namespaces
- [ ] Production namespace created
- [ ] Staging namespace created (if needed)
- [ ] Resource quotas defined (optional)
- [ ] Network policies configured (optional)

### Deployments
- [ ] Resource requests and limits set
- [ ] Replica count appropriate for load
- [ ] Rolling update strategy configured
- [ ] Health checks configured (liveness/readiness)
- [ ] Startup probes configured (if needed)
- [ ] Security context configured (non-root user)
- [ ] Image pull policy set to Always
- [ ] Container image tags use specific versions (not :latest)

### Services
- [ ] Service type appropriate (ClusterIP/NodePort/LoadBalancer)
- [ ] Service ports correctly configured
- [ ] Session affinity configured (if needed)
- [ ] Service selectors match pod labels

### Ingress
- [ ] Ingress controller installed and configured
- [ ] Ingress rules configured correctly
- [ ] TLS/SSL certificates configured
- [ ] HTTP to HTTPS redirect enabled
- [ ] Rate limiting configured (if needed)

### Storage
- [ ] PersistentVolumeClaims configured (if needed)
- [ ] Storage class appropriate for use case
- [ ] Backup strategy for persistent data
- [ ] Storage quotas defined (if needed)

### Secrets and ConfigMaps
- [ ] Secrets created for sensitive data
- [ ] ConfigMaps created for non-sensitive config
- [ ] Secrets not committed to version control
- [ ] Secret rotation strategy defined
- [ ] Base64 encoding verified for secrets

### Auto-scaling
- [ ] Horizontal Pod Autoscaler (HPA) configured
- [ ] Resource metrics available (metrics-server)
- [ ] HPA min/max replicas set appropriately
- [ ] CPU/memory thresholds configured

## Security

### Access Control
- [ ] RBAC configured with least privilege
- [ ] Service accounts created (not using default)
- [ ] Cluster-admin access restricted
- [ ] kubectl access secured
- [ ] kubeconfig files have correct permissions (600)

### Network Security
- [ ] NetworkPolicies implemented (if needed)
- [ ] Pod-to-pod communication restricted (if needed)
- [ ] Ingress traffic secured with TLS
- [ ] Egress traffic controlled (if needed)
- [ ] Firewall rules reviewed and tested

### Container Security
- [ ] Images from trusted sources
- [ ] Images scanned for vulnerabilities
- [ ] Non-root user configured in containers
- [ ] Read-only root filesystem (if possible)
- [ ] Capabilities dropped (if not needed)
- [ ] Security context configured

### Secrets Management
- [ ] Secrets stored in Kubernetes Secrets (not ConfigMaps)
- [ ] Secrets encrypted at rest (etcd encryption)
- [ ] Secret rotation process defined
- [ ] External secret management considered (Vault, etc.)

## Monitoring and Observability

### Metrics
- [ ] Metrics collection configured (Prometheus/metrics-server)
- [ ] Resource usage monitored (CPU, memory, disk)
- [ ] Application metrics collected (if applicable)
- [ ] Alerting rules configured
- [ ] Dashboard configured (Grafana)

### Logging
- [ ] Centralized logging configured (ELK, Loki, etc.)
- [ ] Log retention policy defined
- [ ] Log aggregation working
- [ ] Application logs accessible

### Health Checks
- [ ] Liveness probes configured and tested
- [ ] Readiness probes configured and tested
- [ ] Startup probes configured (if needed)
- [ ] Probe timeouts and thresholds appropriate

### Alerting
- [ ] Critical alerts configured (pod failures, node down)
- [ ] Warning alerts configured (high resource usage)
- [ ] Alert notification channels configured
- [ ] Alert response procedures documented

## Backup and Disaster Recovery

### Backup Strategy
- [ ] Backup process defined
- [ ] etcd backups configured (if using etcd)
- [ ] Persistent volume backups configured
- [ ] Configuration backups (kubeconfig, manifests)
- [ ] Backup retention policy defined
- [ ] Backup restoration tested

### Disaster Recovery
- [ ] Disaster recovery plan documented
- [ ] Recovery time objective (RTO) defined
- [ ] Recovery point objective (RPO) defined
- [ ] Disaster recovery tested
- [ ] Documentation up to date

## Application Configuration

### Environment Variables
- [ ] Environment variables configured correctly
- [ ] Sensitive data in Secrets (not ConfigMaps)
- [ ] Configuration externalized (not hardcoded)
- [ ] Environment-specific configs separated

### Dependencies
- [ ] Database connections configured
- [ ] External service integrations configured
- [ ] API keys and credentials configured
- [ ] Connection pooling configured (if applicable)

### Performance
- [ ] Resource limits appropriate for workload
- [ ] Connection limits configured
- [ ] Timeout values configured
- [ ] Caching configured (if applicable)
- [ ] CDN configured (if applicable)

## CI/CD

### Deployment Pipeline
- [ ] CI/CD pipeline configured
- [ ] Automated testing in pipeline
- [ ] Automated deployment process
- [ ] Rollback procedure defined and tested
- [ ] Deployment notifications configured

### Image Management
- [ ] Container images built automatically
- [ ] Images tagged with version/commit SHA
- [ ] Image registry configured
- [ ] Image scanning in pipeline
- [ ] Image retention policy defined

## Documentation

### Operational Documentation
- [ ] Deployment guide documented
- [ ] Troubleshooting guide created
- [ ] Runbook for common operations
- [ ] Architecture diagram created
- [ ] Network diagram created

### Runbooks
- [ ] How to scale application
- [ ] How to update application
- [ ] How to rollback deployment
- [ ] How to add/remove nodes
- [ ] How to troubleshoot common issues

## Testing

### Functionality Testing
- [ ] Application functionality tested
- [ ] Health endpoints tested
- [ ] Service discovery tested
- [ ] Load balancing tested
- [ ] Failover tested

### Performance Testing
- [ ] Load testing performed
- [ ] Stress testing performed
- [ ] Resource usage under load verified
- [ ] Auto-scaling tested
- [ ] Performance baselines established

### Security Testing
- [ ] Security scan performed
- [ ] Penetration testing (if applicable)
- [ ] Access control tested
- [ ] Network policies tested

## Maintenance

### Updates and Patches
- [ ] Update process documented
- [ ] k3s update procedure tested
- [ ] Container image update process
- [ ] Security patch process defined
- [ ] Maintenance windows scheduled

### Monitoring Maintenance
- [ ] Monitoring dashboards reviewed regularly
- [ ] Alert thresholds reviewed and adjusted
- [ ] Log retention reviewed
- [ ] Backup integrity verified regularly

## Compliance

### Regulatory Requirements
- [ ] Compliance requirements identified
- [ ] Data encryption requirements met
- [ ] Audit logging configured (if required)
- [ ] Access logging configured (if required)
- [ ] Data retention policies implemented

## Post-Deployment

### Go-Live Checklist
- [ ] All pre-deployment checks completed
- [ ] Monitoring active and verified
- [ ] Alerts configured and tested
- [ ] On-call rotation established
- [ ] Documentation accessible to team
- [ ] Access credentials distributed securely
- [ ] Initial backup completed
- [ ] Performance baseline established

### Post-Deployment Monitoring
- [ ] Monitor application for 24-48 hours
- [ ] Review logs for errors
- [ ] Check resource usage trends
- [ ] Verify auto-scaling behavior
- [ ] Confirm backup processes working
- [ ] Gather team feedback

## Review Schedule

- [ ] Weekly: Review metrics and alerts
- [ ] Monthly: Review resource usage and costs
- [ ] Quarterly: Review security and compliance
- [ ] Annually: Review disaster recovery plan
- [ ] As needed: Update documentation

---

## Quick Reference

### Essential Commands

```bash
# Check cluster status
kubectl get nodes
kubectl cluster-info

# Check application status
kubectl get pods -n production
kubectl get svc -n production
kubectl get ingress -n production

# View logs
kubectl logs -f deployment/web-app -n production

# Check resources
kubectl top nodes
kubectl top pods -n production

# Describe resources
kubectl describe pod <pod-name> -n production
kubectl describe node <node-name>

# Events
kubectl get events -n production --sort-by='.lastTimestamp'
```

### Important Files

- `/etc/rancher/k3s/k3s.yaml` - kubeconfig
- `/var/lib/rancher/k3s/server/node-token` - Node token
- `k8s/*.yaml` - Application configurations

### Support Resources

- [k3s Documentation](https://docs.k3s.io/)
- [Kubernetes Documentation](https://kubernetes.io/docs/)
- [Kubernetes Best Practices](https://kubernetes.io/docs/concepts/security/best-practices/)
