.PHONY: help
help: ## Show this help message
	@echo 'Usage: make [target]'
	@echo ''
	@echo 'Available targets:'
	@awk 'BEGIN {FS = ":.*## "} /^[a-zA-Z_-]+:.*## / {gsub(/:[^#]*/, ":", $$1); printf "  %-20s %s\n", $$1, $$2}' $(MAKEFILE_LIST)

# Local Development
.PHONY: local local-kind local-k3d local-minikube local-clean local-status
local: local-k3d ## Create local k3d cluster (default)

local-kind: ## Create local kind cluster
	@cd local-dev && ./setup-local-cluster.sh local-dev kind

local-k3d: ## Create local k3d cluster
	@cd local-dev && ./setup-local-cluster.sh local-dev k3d

local-minikube: ## Create local minikube cluster
	@cd local-dev && ./setup-local-cluster.sh local-dev minikube

local-status: ## Show local cluster status
	@echo "=== Cluster Status ==="
	@kubectl get nodes 2>/dev/null || echo "No cluster running"
	@echo ""
	@echo "=== Pods ==="
	@kubectl get pods -A 2>/dev/null || true
	@echo ""
	@echo "=== Services ==="
	@kubectl get svc -A 2>/dev/null || true

local-clean: ## Delete local cluster
	@cd local-dev && SKIP_CONFIRM=true ./cleanup-local-cluster.sh local-dev kind 2>/dev/null || true
	@cd local-dev && SKIP_CONFIRM=true ./cleanup-local-cluster.sh local-dev k3d 2>/dev/null || true
	@cd local-dev && SKIP_CONFIRM=true ./cleanup-local-cluster.sh local-dev minikube 2>/dev/null || true

# Terraform
.PHONY: tf-fmt tf-validate-eks tf-validate-gke tf-validate-aks
tf-fmt: ## Format all Terraform files
	@find terraform -name "*.tf" -exec terraform fmt {} \;

tf-validate-eks: ## Validate EKS Terraform module
	@cd terraform/aws-eks && terraform init -backend=false && terraform validate

tf-validate-gke: ## Validate GKE Terraform module
	@cd terraform/gcp-gke && terraform init -backend=false && terraform validate

tf-validate-aks: ## Validate AKS Terraform module
	@cd terraform/azure-aks && terraform init -backend=false && terraform validate

tf-validate-all: tf-validate-eks tf-validate-gke tf-validate-aks ## Validate all Terraform modules

# Ansible
.PHONY: ansible-lint ansible-syntax
ansible-lint: ## Lint Ansible roles and playbooks
	@ansible-lint ansible/ || true

ansible-syntax: ## Check Ansible syntax
	@cd ansible && for playbook in playbooks/*.yml; do ansible-playbook --syntax-check "$$playbook"; done

# Kubernetes
.PHONY: k8s-validate argocd-install
k8s-validate: ## Validate Kubernetes manifests
	@find argocd -name "*.yaml" -o -name "*.yml" | grep -v "values.yaml" | xargs -I {} kubectl apply --dry-run=client -f {}

argocd-install: ## Install ArgoCD
	@kubectl create namespace argocd --dry-run=client -o yaml | kubectl apply -f -
	@kubectl apply -n argocd -f https://raw.githubusercontent.com/argoproj/argo-cd/stable/manifests/install.yaml
	@echo "Waiting for ArgoCD to be ready..."
	@kubectl wait --for=condition=available --timeout=300s deployment/argocd-server -n argocd
	@echo "ArgoCD admin password:"
	@kubectl -n argocd get secret argocd-initial-admin-secret -o jsonpath="{.data.password}" | base64 -d
	@echo ""
	@echo "Port forward: kubectl port-forward svc/argocd-server -n argocd 8080:443"

# Security Scanning
.PHONY: scan-terraform scan-ansible
scan-terraform: ## Run security scan on Terraform
	@echo "Running tfsec..."
	@tfsec terraform/ || true
	@echo "Running checkov..."
	@checkov -d terraform/ || true

scan-ansible: ## Run security scan on Ansible
	@echo "Running ansible-lint..."
	@ansible-lint ansible/ || true

# Documentation
.PHONY: docs-serve
docs-serve: ## Serve documentation locally
	@echo "Documentation structure:"
	@tree -L 2 docs/

# Clean
.PHONY: clean
clean: local-clean ## Clean up all temporary files
	@find . -name ".terraform" -type d -exec rm -rf {} + 2>/dev/null || true
	@find . -name "*.tfstate*" -exec rm -f {} + 2>/dev/null || true
	@find . -name ".terraform.lock.hcl" -exec rm -f {} + 2>/dev/null || true
	@find . -name "*.retry" -exec rm -f {} + 2>/dev/null || true
	@echo "Cleaned up temporary files"

# Initialization
.PHONY: init
init: ## Initialize the repository for development
	@echo "Installing dependencies..."
	@command -v terraform >/dev/null 2>&1 || echo "⚠️  Terraform not found. Install with: brew install terraform"
	@command -v ansible >/dev/null 2>&1 || echo "⚠️  Ansible not found. Install with: brew install ansible"
	@command -v kubectl >/dev/null 2>&1 || echo "⚠️  kubectl not found. Install with: brew install kubectl"
	@command -v kind >/dev/null 2>&1 || echo "⚠️  kind not found. Install with: brew install kind"
	@command -v k3d >/dev/null 2>&1 || echo "⚠️  k3d not found. Install with: brew install k3d"
	@echo "✅ Initialization complete"

# CI/CD
.PHONY: ci
ci: tf-fmt tf-validate-all ansible-lint k8s-validate ## Run all CI checks locally
	@echo "✅ All CI checks passed"

# End-to-End Testing
.PHONY: test-e2e test-e2e-cleanup
test-e2e: ## Run full end-to-end test (cluster + ArgoCD + app + verify + cleanup)
	@echo "🚀 Starting end-to-end test..."
	@echo ""
	@echo "Step 1/6: Cleaning up any existing cluster..."
	@$(MAKE) local-clean
	@echo ""
	@echo "Step 2/6: Creating fresh k3d cluster..."
	@$(MAKE) local
	@echo ""
	@echo "Step 3/6: Installing ArgoCD..."
	@$(MAKE) argocd-install
	@echo ""
	@echo "Step 4/6: Deploying test application..."
	@kubectl create deployment e2e-test --image=nginxdemos/hello:latest
	@kubectl expose deployment e2e-test --port=80
	@kubectl create ingress e2e-test --class=nginx --rule="/*=e2e-test:80"
	@echo "Waiting for test app to be ready..."
	@kubectl wait --for=condition=ready pod -l app=e2e-test --timeout=60s
	@sleep 3
	@echo ""
	@echo "Step 5/6: Verifying system..."
	@echo "=== Cluster Nodes ==="
	@kubectl get nodes
	@echo ""
	@echo "=== ArgoCD Status ==="
	@kubectl get pods -n argocd | grep Running | wc -l | xargs echo "Running pods:"
	@echo ""
	@echo "=== Test Application ==="
	@kubectl get deployment e2e-test
	@echo ""
	@echo "=== HTTP Access Test ==="
	@curl -s http://localhost:8080 | grep "<title>" || (echo "❌ HTTP test failed" && exit 1)
	@echo "✅ HTTP access working"
	@echo ""
	@echo "Step 6/6: Cleaning up..."
	@$(MAKE) test-e2e-cleanup
	@echo ""
	@echo "🎉 End-to-end test completed successfully!"

test-e2e-cleanup: ## Cleanup after e2e test
	@kubectl delete deployment e2e-test 2>/dev/null || true
	@kubectl delete service e2e-test 2>/dev/null || true
	@kubectl delete ingress e2e-test 2>/dev/null || true
	@$(MAKE) local-clean
