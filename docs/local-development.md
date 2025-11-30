# Local Kubernetes Development on macOS

This guide covers setting up and running Kubernetes clusters locally on your Mac for development and testing.

## Overview

Several tools are available for running Kubernetes locally on macOS:

| Tool | Pros | Cons | Best For |
|------|------|------|----------|
| **kind** | Fast, lightweight, multi-node | Requires Docker | Testing multi-node setups |
| **k3d** | Fast, lightweight k3s in Docker | Limited features | Quick dev clusters |
| **Minikube** | Feature-rich, multiple drivers | Slower startup | Feature testing |
| **Docker Desktop** | Built-in, easy setup | Single node, resource heavy | Simplest option |
| **Colima** | Lightweight, Docker alternative | Newer, less mature | Resource-constrained Macs |

## Quick Start

### Option 1: kind (Kubernetes IN Docker) - **Recommended**

kind is the fastest and most flexible option for local development.

#### Install

```bash
# Install Docker Desktop first from https://www.docker.com/products/docker-desktop/

# Install kind
brew install kind

# Verify installation
kind version
```

#### Create Cluster

```bash
# Simple single-node cluster
kind create cluster --name dev

# Multi-node cluster
kind create cluster --name dev --config local-dev/kind-config.yaml

# Verify
kubectl cluster-info --context kind-dev
kubectl get nodes
```

#### Delete Cluster

```bash
kind delete cluster --name dev
```

### Option 2: k3d (k3s in Docker)

k3d runs Rancher's lightweight k3s distribution in Docker.

#### Install

```bash
brew install k3d

# Verify
k3d version
```

#### Create Cluster

```bash
# Simple cluster
k3d cluster create dev

# With custom config
k3d cluster create dev --config local-dev/k3d-config.yaml

# Cluster with load balancer exposed
k3d cluster create dev \
  --api-port 6550 \
  --servers 1 \
  --agents 2 \
  --port "8080:80@loadbalancer"

# Verify
kubectl cluster-info
```

#### Delete Cluster

```bash
k3d cluster delete dev
```

### Option 3: Minikube

Minikube is the most mature option with extensive driver support.

#### Install

```bash
brew install minikube

# Verify
minikube version
```

#### Create Cluster

```bash
# Using Docker driver (default)
minikube start --driver=docker

# With custom resources
minikube start \
  --cpus=4 \
  --memory=8192 \
  --disk-size=20g \
  --kubernetes-version=v1.28.0

# Verify
kubectl get nodes
```

#### Useful Commands

```bash
# Access dashboard
minikube dashboard

# SSH into node
minikube ssh

# Stop cluster (preserves state)
minikube stop

# Delete cluster
minikube delete
```

### Option 4: Docker Desktop Kubernetes

Simplest option, built into Docker Desktop.

#### Enable

1. Open Docker Desktop
2. Go to Settings → Kubernetes
3. Check "Enable Kubernetes"
4. Click "Apply & Restart"

```bash
# Verify
kubectl config use-context docker-desktop
kubectl get nodes
```

### Option 5: Colima (Lightweight Docker Alternative)

Colima is a lightweight alternative to Docker Desktop.

#### Install

```bash
brew install colima

# Start with Kubernetes
colima start --kubernetes

# Verify
kubectl get nodes
```

## Pre-configured Cluster Configurations

### kind Multi-Node Configuration

Create `local-dev/kind-config.yaml`:

```yaml
kind: Cluster
apiVersion: kind.x-k8s.io/v1alpha4
name: dev
nodes:
  - role: control-plane
    kubeadmConfigPatches:
      - |
        kind: InitConfiguration
        nodeRegistration:
          kubeletExtraArgs:
            node-labels: "ingress-ready=true"
    extraPortMappings:
      - containerPort: 80
        hostPort: 80
        protocol: TCP
      - containerPort: 443
        hostPort: 443
        protocol: TCP
  - role: worker
  - role: worker
```

```bash
kind create cluster --config local-dev/kind-config.yaml
```

### k3d Multi-Node Configuration

Create `local-dev/k3d-config.yaml`:

```yaml
apiVersion: k3d.io/v1alpha5
kind: Simple
metadata:
  name: dev
servers: 1
agents: 2
image: rancher/k3s:v1.28.2-k3s1
ports:
  - port: 8080:80
    nodeFilters:
      - loadbalancer
  - port: 8443:443
    nodeFilters:
      - loadbalancer
options:
  k3s:
    extraArgs:
      - arg: --disable=traefik
        nodeFilters:
          - server:*
```

```bash
k3d cluster create --config local-dev/k3d-config.yaml
```

## Install Common Components

### Install Ingress Controller

```bash
# For kind
kubectl apply -f https://raw.githubusercontent.com/kubernetes/ingress-nginx/main/deploy/static/provider/kind/deploy.yaml

# For k3d/minikube
kubectl apply -f https://raw.githubusercontent.com/kubernetes/ingress-nginx/main/deploy/static/provider/cloud/deploy.yaml

# Wait for it to be ready
kubectl wait --namespace ingress-nginx \
  --for=condition=ready pod \
  --selector=app.kubernetes.io/component=controller \
  --timeout=90s
```

### Install Metrics Server

```bash
kubectl apply -f https://github.com/kubernetes-sigs/metrics-server/releases/latest/download/components.yaml

# For local clusters, patch to disable TLS verification
kubectl patch deployment metrics-server -n kube-system \
  --type='json' \
  -p='[{"op": "add", "path": "/spec/template/spec/containers/0/args/-", "value": "--kubelet-insecure-tls"}]'
```

### Install ArgoCD

```bash
kubectl create namespace argocd
kubectl apply -n argocd -f https://raw.githubusercontent.com/argoproj/argo-cd/stable/manifests/install.yaml

# Access ArgoCD UI
kubectl port-forward svc/argocd-server -n argocd 8080:443

# Get admin password
kubectl -n argocd get secret argocd-initial-admin-secret \
  -o jsonpath="{.data.password}" | base64 -d
```

## Helper Scripts

### Create All-in-One Setup Script

Create `local-dev/setup-local-cluster.sh`:

```bash
#!/bin/bash
set -euo pipefail

CLUSTER_NAME=${1:-dev}
CLUSTER_TYPE=${2:-kind}

echo "Creating $CLUSTER_TYPE cluster: $CLUSTER_NAME"

case "$CLUSTER_TYPE" in
  kind)
    if [ -f "local-dev/kind-config.yaml" ]; then
      kind create cluster --name "$CLUSTER_NAME" --config local-dev/kind-config.yaml
    else
      kind create cluster --name "$CLUSTER_NAME"
    fi
    ;;
  k3d)
    if [ -f "local-dev/k3d-config.yaml" ]; then
      k3d cluster create "$CLUSTER_NAME" --config local-dev/k3d-config.yaml
    else
      k3d cluster create "$CLUSTER_NAME"
    fi
    ;;
  minikube)
    minikube start --profile="$CLUSTER_NAME"
    ;;
  *)
    echo "Unknown cluster type: $CLUSTER_TYPE"
    echo "Usage: $0 <cluster-name> <kind|k3d|minikube>"
    exit 1
    ;;
esac

echo "Cluster created successfully!"
echo "Installing essential components..."

# Install ingress-nginx
echo "Installing ingress-nginx..."
if [ "$CLUSTER_TYPE" == "kind" ]; then
  kubectl apply -f https://raw.githubusercontent.com/kubernetes/ingress-nginx/main/deploy/static/provider/kind/deploy.yaml
else
  kubectl apply -f https://raw.githubusercontent.com/kubernetes/ingress-nginx/main/deploy/static/provider/cloud/deploy.yaml
fi

# Install metrics-server
echo "Installing metrics-server..."
kubectl apply -f https://github.com/kubernetes-sigs/metrics-server/releases/latest/download/components.yaml
kubectl patch deployment metrics-server -n kube-system \
  --type='json' \
  -p='[{"op": "add", "path": "/spec/template/spec/containers/0/args/-", "value": "--kubelet-insecure-tls"}]' || true

echo "Setup complete!"
echo "Cluster info:"
kubectl cluster-info
echo ""
echo "Nodes:"
kubectl get nodes
```

Make it executable:

```bash
chmod +x local-dev/setup-local-cluster.sh

# Use it
./local-dev/setup-local-cluster.sh dev kind
```

### Cleanup Script

Create `local-dev/cleanup-local-cluster.sh`:

```bash
#!/bin/bash
set -euo pipefail

CLUSTER_NAME=${1:-dev}
CLUSTER_TYPE=${2:-kind}

echo "Deleting $CLUSTER_TYPE cluster: $CLUSTER_NAME"

case "$CLUSTER_TYPE" in
  kind)
    kind delete cluster --name "$CLUSTER_NAME"
    ;;
  k3d)
    k3d cluster delete "$CLUSTER_NAME"
    ;;
  minikube)
    minikube delete --profile="$CLUSTER_NAME"
    ;;
  *)
    echo "Unknown cluster type: $CLUSTER_TYPE"
    exit 1
    ;;
esac

echo "Cluster deleted successfully!"
```

## Resource Management

### Recommended Resource Allocation

For local development on Mac:

```bash
# Minimal (testing)
minikube start --cpus=2 --memory=4096 --disk-size=10g

# Development
minikube start --cpus=4 --memory=8192 --disk-size=20g

# Full stack testing
minikube start --cpus=6 --memory=16384 --disk-size=40g
```

### Monitor Resource Usage

```bash
# Docker stats
docker stats

# kubectl top (requires metrics-server)
kubectl top nodes
kubectl top pods -A
```

## Troubleshooting

### Port Conflicts

```bash
# Find process using port
lsof -i :8080

# Kill process
kill -9 <PID>
```

### DNS Issues

```bash
# Test DNS
kubectl run -it --rm debug --image=busybox --restart=Never -- nslookup kubernetes.default

# Check CoreDNS
kubectl get pods -n kube-system -l k8s-app=kube-dns
kubectl logs -n kube-system -l k8s-app=kube-dns
```

### Image Pull Issues

```bash
# For kind, load images directly
docker pull nginx:latest
kind load docker-image nginx:latest --name dev

# For k3d
k3d image import nginx:latest -c dev
```

### Reset Everything

```bash
# kind
kind delete clusters --all

# k3d
k3d cluster delete --all

# minikube
minikube delete --all --purge

# Docker Desktop - Reset from UI
```

## Performance Tips

1. **Use kind** for fastest startup and best multi-node support
2. **Allocate sufficient resources** in Docker Desktop preferences
3. **Disable swap** if using Minikube with VM drivers
4. **Use local image registry** to avoid pulling images repeatedly
5. **Clean up unused images**: `docker system prune -a`

## Comparison Matrix

| Feature | kind | k3d | Minikube | Docker Desktop |
|---------|------|-----|----------|----------------|
| Startup Speed | ⚡⚡⚡ | ⚡⚡⚡ | ⚡⚡ | ⚡⚡ |
| Multi-node | ✅ | ✅ | ✅ | ❌ |
| LoadBalancer | ⚠️ | ✅ | ✅ | ✅ |
| Resource Usage | Low | Low | Medium | Medium-High |
| Feature Completeness | High | Medium | Very High | High |
| Setup Complexity | Low | Low | Medium | Very Low |

## Next Steps

1. Choose your preferred local cluster tool
2. Run the setup script from `local-dev/`
3. Test deploying applications from `argocd/apps/`
4. Experiment with Terraform modules in a safe local environment

## Additional Resources

- [kind Documentation](https://kind.sigs.k8s.io/)
- [k3d Documentation](https://k3d.io/)
- [Minikube Documentation](https://minikube.sigs.k8s.io/)
- [Colima GitHub](https://github.com/abiosoft/colima)
