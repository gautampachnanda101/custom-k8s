# Custom Kubernetes Infrastructure Platform

Production-ready infrastructure-as-code repository for deploying Kubernetes clusters across multiple cloud providers with GitOps automation.

## Overview

This repository provides:
- **Terraform modules** for deploying managed Kubernetes clusters (EKS, GKE, AKS)
- **Ansible roles** for cluster configuration and management
- **ArgoCD GitOps** bootstrap scaffolding for application deployment
- **CI/CD pipelines** for automated testing and deployment

## Repository Structure

```
.
├── terraform/              # Terraform infrastructure modules
│   ├── aws-eks/           # AWS EKS cluster module
│   ├── gcp-gke/           # GCP GKE cluster module
│   ├── azure-aks/         # Azure AKS cluster module
│   └── modules/           # Shared Terraform modules
├── ansible/               # Ansible roles and playbooks
│   ├── roles/            # Ansible roles
│   └── playbooks/        # Ansible playbooks
├── argocd/               # ArgoCD GitOps configurations
│   ├── bootstrap/        # Bootstrap manifests
│   ├── apps/             # Application definitions
│   └── projects/         # ArgoCD projects
├── .github/              # GitHub Actions CI/CD
└── docs/                 # Additional documentation
```

## Prerequisites

- Terraform >= 1.5.0
- Ansible >= 2.14
- kubectl >= 1.27
- Cloud provider CLI tools:
  - AWS CLI (for EKS)
  - gcloud SDK (for GKE)
  - Azure CLI (for AKS)

## Quick Start

### 1. Deploy Infrastructure with Terraform

```bash
# AWS EKS
cd terraform/aws-eks
terraform init
terraform plan
terraform apply

# GCP GKE
cd terraform/gcp-gke
terraform init
terraform plan
terraform apply

# Azure AKS
cd terraform/azure-aks
terraform init
terraform plan
terraform apply
```

### 2. Configure Cluster with Ansible

```bash
cd ansible
ansible-playbook -i inventory/production playbooks/configure-cluster.yml
```

### 3. Bootstrap ArgoCD

```bash
cd argocd/bootstrap
kubectl apply -f namespace.yml
kubectl apply -f argocd-install.yml
kubectl apply -f root-app.yml
```

## Features

### Terraform Modules

- **AWS EKS**: VPC, EKS cluster, managed node groups, OIDC, IAM roles
- **GCP GKE**: VPC, GKE cluster, node pools, Workload Identity
- **Azure AKS**: VNET, AKS cluster, node pools, managed identities

### Ansible Roles

- Control plane configuration
- Worker node setup
- Security hardening
- Monitoring and logging setup

### ArgoCD GitOps

- Application deployment automation
- Multi-environment support
- Helm chart management
- Sync policies and health checks

## Documentation

- [Terraform Modules](docs/terraform.md)
- [Ansible Roles](docs/ansible.md)
- [ArgoCD Setup](docs/argocd.md)
- [CI/CD Pipeline](docs/cicd.md)

## Security

- RBAC enabled by default
- Network policies configured
- Pod security standards enforced
- Secrets managed via external secrets operator

## Contributing

See [CONTRIBUTING.md](CONTRIBUTING.md) for development guidelines.

## License

MIT License - See [LICENSE](LICENSE) for details.
