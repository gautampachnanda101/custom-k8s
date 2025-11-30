# Local Development Setup

Quick setup scripts for running Kubernetes clusters locally on your Mac.

## Quick Start

### 1. kind (Recommended)

```bash
./setup-local-cluster.sh local-dev kind
```

### 2. k3d

```bash
./setup-local-cluster.sh local-dev k3d
```

### 3. Minikube

```bash
./setup-local-cluster.sh local-dev minikube
```

## What Gets Installed

The setup script will:

1. ✅ Create a multi-node Kubernetes cluster
2. ✅ Install ingress-nginx controller
3. ✅ Install metrics-server
4. ✅ Configure kubectl context

## Cluster Configurations

### kind (kind-config.yaml)

- 1 control-plane node
- 2 worker nodes
- Port forwarding for HTTP (80) and HTTPS (443)
- Pod subnet: 10.244.0.0/16
- Service subnet: 10.96.0.0/12

### k3d (k3d-config.yaml)

- 1 server node
- 2 agent nodes
- Built-in load balancer
- Port forwarding for HTTP (8080) and HTTPS (8443)

## Cleanup

To delete a cluster:

```bash
./cleanup-local-cluster.sh local-dev kind
```

## Testing the Cluster

### Deploy a test application

```bash
kubectl create deployment nginx --image=nginx
kubectl expose deployment nginx --port=80 --type=LoadBalancer

# For kind/k3d
kubectl port-forward svc/nginx 8080:80

# Access at http://localhost:8080
```

### Check cluster health

```bash
kubectl cluster-info
kubectl get nodes
kubectl get pods -A
kubectl top nodes  # Requires metrics-server
```

## Customization

You can modify the configuration files:

- `kind-config.yaml` - kind cluster configuration
- `k3d-config.yaml` - k3d cluster configuration

Then re-run the setup script.

## Troubleshooting

### Port already in use

```bash
# Find process using port 80
lsof -i :80

# Kill it if needed
kill -9 <PID>
```

### Docker not running

```bash
# Start Docker Desktop
open -a Docker
```

### Cluster creation fails

```bash
# Clean up and try again
./cleanup-local-cluster.sh local-dev kind
./setup-local-cluster.sh local-dev kind
```

## Full Documentation

See [../docs/local-development.md](../docs/local-development.md) for comprehensive guide.
