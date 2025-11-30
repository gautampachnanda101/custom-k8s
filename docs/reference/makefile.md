# Makefile Reference

Complete reference for all available Makefile targets in the Custom Kubernetes Platform.

## Usage

```bash
make [target]
```

Run `make help` to see all available targets with descriptions.

## Local Development

### `make local`
**Alias for:** `make local-k3d`

Creates a local k3d Kubernetes cluster with all essential components.

```bash
make local
```

**What it does:**
- Creates a 3-node k3d cluster (1 control-plane, 2 workers)
- Installs ingress-nginx controller
- Installs metrics-server
- Configures port mappings (8080:80, 8443:443)

### `make local-kind`
Creates a local kind (Kubernetes IN Docker) cluster.

```bash
make local-kind
```

**Configuration:** Uses [`local-dev/kind-config.yaml`](../../local-dev/kind-config.yaml)

### `make local-k3d`
Creates a local k3d cluster.

```bash
make local-k3d
```

**Configuration:** Uses [`local-dev/k3d-config.yaml`](../../local-dev/k3d-config.yaml)

### `make local-minikube`
Creates a local minikube cluster.

```bash
make local-minikube
```

**Specifications:**
- Driver: docker
- CPUs: 4
- Memory: 8192MB
- Disk: 20GB
- Kubernetes: v1.28.0

### `make local-status`
Shows the current status of the local cluster.

```bash
make local-status
```

**Output includes:**
- Node status
- All pods across namespaces
- All services across namespaces

### `make local-clean`
Deletes all local clusters (kind, k3d, and minikube).

```bash
make local-clean
```

!!! warning
    This will delete **all** local clusters without confirmation!

## Terraform

### `make tf-fmt`
Formats all Terraform files in the repository.

```bash
make tf-fmt
```

### `make tf-validate-eks`
Validates the AWS EKS Terraform module.

```bash
make tf-validate-eks
```

### `make tf-validate-gke`
Validates the GCP GKE Terraform module.

```bash
make tf-validate-gke
```

### `make tf-validate-aks`
Validates the Azure AKS Terraform module.

```bash
make tf-validate-aks
```

### `make tf-validate-all`
Validates all Terraform modules (EKS, GKE, AKS).

```bash
make tf-validate-all
```

**Equivalent to:**
```bash
make tf-validate-eks tf-validate-gke tf-validate-aks
```

## Ansible

### `make ansible-lint`
Runs ansible-lint on all roles and playbooks.

```bash
make ansible-lint
```

!!! note
    Errors are non-fatal and won't stop execution.

### `make ansible-syntax`
Checks Ansible playbook syntax.

```bash
make ansible-syntax
```

## Kubernetes

### `make k8s-validate`
Validates all Kubernetes manifests using `kubectl apply --dry-run`.

```bash
make k8s-validate
```

**Validates:**
- ArgoCD bootstrap manifests
- ArgoCD application definitions
- ArgoCD projects

!!! tip
    Excludes Helm values files (pattern: `*values.yaml`)

### `make argocd-install`
Installs ArgoCD on the current Kubernetes cluster.

```bash
make argocd-install
```

**Steps:**
1. Creates `argocd` namespace
2. Installs ArgoCD from official manifest
3. Waits for deployment to be ready (timeout: 5 minutes)
4. Displays admin password

**Output:**
```
ArgoCD admin password:
<password>

Port forward: kubectl port-forward svc/argocd-server -n argocd 8080:443
```

## Security Scanning

### `make scan-terraform`
Runs security scans on Terraform code.

```bash
make scan-terraform
```

**Tools used:**
- tfsec
- checkov

### `make scan-ansible`
Runs security scans on Ansible code.

```bash
make scan-ansible
```

**Tools used:**
- ansible-lint

## CI/CD

### `make ci`
Runs all CI checks locally.

```bash
make ci
```

**Runs:**
1. `make tf-fmt`
2. `make tf-validate-all`
3. `make ansible-lint`
4. `make k8s-validate`

**Use this before pushing to ensure CI will pass!**

## End-to-End Testing

### `make test-e2e`
Runs a complete end-to-end test of the local development workflow.

```bash
make test-e2e
```

**Test Steps:**
1. **Cleanup** - Removes any existing clusters
2. **Create Cluster** - Creates fresh k3d cluster
3. **Install ArgoCD** - Installs ArgoCD components
4. **Deploy Test App** - Deploys nginxdemos/hello application
5. **Verify** - Tests HTTP access on localhost:8080
6. **Cleanup** - Removes test app and cluster

**Duration:** ~2-3 minutes

**Exit Codes:**
- `0` - All tests passed
- `1` - Test failed

!!! success "Fully Automated"
    No manual steps required! This target does everything automatically.

### `make test-e2e-cleanup`
Cleanup helper for e2e tests (removes test resources).

```bash
make test-e2e-cleanup
```

## Utilities

### `make clean`
Cleans up all temporary files and local clusters.

```bash
make clean
```

**Removes:**
- `.terraform` directories
- `*.tfstate*` files
- `.terraform.lock.hcl` files
- `*.retry` files
- All local clusters

### `make init`
Initializes the repository for development.

```bash
make init
```

**Checks for:**
- terraform
- ansible
- kubectl
- kind
- k3d

**Provides install instructions for missing tools.**

### `make docs-serve`
Serves documentation locally (if mkdocs is configured).

```bash
make docs-serve
```

### `make help`
Shows this help message.

```bash
make help
```

## Common Workflows

### Start Local Development
```bash
# Create cluster
make local

# Check status
make local-status

# Install ArgoCD
make argocd-install
```

### Run All Validations
```bash
make ci
```

### Test Full Workflow
```bash
make test-e2e
```

### Clean Everything
```bash
make clean
```

## Environment Variables

### `SKIP_CONFIRM`
Skip confirmation prompts in cleanup scripts.

```bash
SKIP_CONFIRM=true make local-clean
```

### `AUTO_INSTALL`
Automatically install missing tools in setup scripts.

```bash
AUTO_INSTALL=true make local
```

## Tips and Tricks

!!! tip "Parallel Execution"
    Make supports parallel execution with `-j`:
    ```bash
    make -j4 tf-validate-all
    ```

!!! tip "Dry Run"
    See what Make would do without executing:
    ```bash
    make -n local
    ```

!!! tip "Silent Mode"
    Suppress command echoing:
    ```bash
    make -s help
    ```
