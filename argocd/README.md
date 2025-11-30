# ArgoCD GitOps Bootstrap

This directory contains ArgoCD configurations for GitOps-based application deployment.

## Overview

ArgoCD is a declarative, GitOps continuous delivery tool for Kubernetes. This setup uses the "App of Apps" pattern to manage all applications from a single root application.

## Directory Structure

```
argocd/
├── bootstrap/          # ArgoCD installation manifests
│   ├── namespace.yaml
│   ├── install.yaml
│   └── argocd-values.yaml
├── apps/              # Application definitions
│   ├── root-app.yaml
│   └── infrastructure.yaml
└── projects/          # ArgoCD projects
    └── infrastructure.yaml
```

## Quick Start

### 1. Install ArgoCD

#### Option A: Using kubectl (simplest)

```bash
# Create namespace
kubectl create namespace argocd

# Install ArgoCD
kubectl apply -n argocd -f https://raw.githubusercontent.com/argoproj/argo-cd/stable/manifests/install.yaml

# Wait for ArgoCD to be ready
kubectl wait --for=condition=available --timeout=300s deployment/argocd-server -n argocd
```

#### Option B: Using Helm (recommended for production)

```bash
# Add Helm repository
helm repo add argo https://argoproj.github.io/argo-helm
helm repo update

# Install with custom values
helm install argocd argo/argo-cd \
  --namespace argocd \
  --create-namespace \
  -f bootstrap/argocd-values.yaml
```

### 2. Access ArgoCD UI

```bash
# Get initial admin password
kubectl -n argocd get secret argocd-initial-admin-secret \
  -o jsonpath="{.data.password}" | base64 -d
echo

# Port forward to access UI
kubectl port-forward svc/argocd-server -n argocd 8080:443

# Open browser to https://localhost:8080
# Username: admin
# Password: (from command above)
```

### 3. Install ArgoCD CLI (optional but recommended)

```bash
# macOS
brew install argocd

# Linux
curl -sSL -o /usr/local/bin/argocd https://github.com/argoproj/argo-cd/releases/latest/download/argocd-linux-amd64
chmod +x /usr/local/bin/argocd

# Login via CLI
argocd login localhost:8080 --username admin --password <password>

# Change admin password
argocd account update-password
```

### 4. Bootstrap Applications

#### Update Repository URL

Edit the following files and replace with your Git repository:
- `apps/root-app.yaml`
- `apps/infrastructure.yaml`

```yaml
spec:
  source:
    repoURL: https://github.com/your-org/your-repo.git  # Change this
```

#### Apply Root Application

```bash
# Apply AppProjects
kubectl apply -f projects/

# Apply root application (App of Apps)
kubectl apply -f apps/root-app.yaml
```

The root application will automatically deploy all other applications defined in the `apps/` directory.

## App of Apps Pattern

The "App of Apps" pattern allows you to manage all applications from a single root application:

```
root-app (monitors argocd/apps/)
  ├── infrastructure
  │   ├── ingress-nginx
  │   ├── cert-manager
  │   └── ...
  ├── monitoring
  │   ├── prometheus
  │   ├── grafana
  │   └── ...
  └── applications
      ├── app1
      ├── app2
      └── ...
```

## Creating New Applications

### 1. Create Application Manifest

Create a new file in `apps/` directory:

```yaml
# apps/my-app.yaml
apiVersion: argoproj.io/v1alpha1
kind: Application
metadata:
  name: my-app
  namespace: argocd
spec:
  project: default
  source:
    repoURL: https://github.com/your-org/your-repo.git
    targetRevision: HEAD
    path: kubernetes/my-app
  destination:
    server: https://kubernetes.default.svc
    namespace: my-app
  syncPolicy:
    automated:
      prune: true
      selfHeal: true
    syncOptions:
      - CreateNamespace=true
```

### 2. Commit and Push

```bash
git add apps/my-app.yaml
git commit -m "Add my-app application"
git push
```

ArgoCD will automatically detect and deploy the new application.

## Projects

ArgoCD Projects provide logical grouping and RBAC:

- **infrastructure**: Core platform services (ingress, cert-manager, etc.)
- **monitoring**: Observability stack (Prometheus, Grafana, etc.)
- **applications**: User-facing applications

## Sync Policies

### Manual Sync
```yaml
syncPolicy: {}
```

### Automated Sync
```yaml
syncPolicy:
  automated:
    prune: true      # Delete resources not in Git
    selfHeal: true   # Automatically sync when cluster state differs
```

### Sync Windows
Define maintenance windows in AppProject:
```yaml
syncWindows:
  - kind: allow
    schedule: '0 2 * * *'  # 2 AM daily
    duration: 2h
```

## Common Operations

### View Application Status
```bash
# CLI
argocd app list
argocd app get my-app

# kubectl
kubectl get applications -n argocd
kubectl describe application my-app -n argocd
```

### Manual Sync
```bash
# CLI
argocd app sync my-app

# kubectl
kubectl patch application my-app -n argocd \
  --type merge \
  -p '{"operation":{"initiatedBy":{"username":"admin"},"sync":{}}}'
```

### Rollback
```bash
argocd app rollback my-app
```

### Diff
```bash
argocd app diff my-app
```

## Monitoring and Observability

### Prometheus Metrics

ArgoCD exposes Prometheus metrics:
```bash
kubectl port-forward svc/argocd-metrics -n argocd 8082:8082
curl http://localhost:8082/metrics
```

### Notifications

Configure notifications in `argocd-values.yaml`:

```yaml
notifications:
  enabled: true
  notifiers:
    service.slack: |
      token: $slack-token
  templates:
    template.app-deployed: |
      message: Application {{.app.metadata.name}} is now running.
  triggers:
    trigger.on-deployed: |
      - when: app.status.operationState.phase in ['Succeeded']
        send: [app-deployed]
```

## Security Best Practices

1. **Change Default Password**: Immediately change the admin password
2. **Enable RBAC**: Configure proper RBAC policies
3. **Use Private Repos**: Configure SSH keys or tokens for private repositories
4. **Enable SSO**: Integrate with Dex for SSO (OIDC, SAML)
5. **Network Policies**: Restrict ArgoCD network access
6. **Audit Logs**: Enable audit logging for compliance

## Troubleshooting

### Application OutOfSync

```bash
# View diff
argocd app diff my-app

# Sync
argocd app sync my-app

# Hard refresh (ignore cache)
argocd app get my-app --hard-refresh
```

### Sync Failures

```bash
# View logs
kubectl logs -n argocd deployment/argocd-application-controller

# Describe application
kubectl describe application my-app -n argocd
```

### Repository Connection Issues

```bash
# Test repository connection
argocd repo list

# Add repository
argocd repo add https://github.com/your-org/your-repo.git \
  --username <username> \
  --password <password or token>
```

## Additional Resources

- [ArgoCD Documentation](https://argo-cd.readthedocs.io/)
- [ArgoCD Best Practices](https://argo-cd.readthedocs.io/en/stable/user-guide/best_practices/)
- [App of Apps Pattern](https://argo-cd.readthedocs.io/en/stable/operator-manual/cluster-bootstrapping/)
- [ArgoCD Notifications](https://argocd-notifications.readthedocs.io/)
