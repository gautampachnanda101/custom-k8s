# Contributing to Custom Kubernetes Infrastructure Platform

Thank you for your interest in contributing! This document provides guidelines for contributing to this project.

## Development Setup

### Prerequisites

- Terraform >= 1.5.0
- Ansible >= 2.14
- kubectl >= 1.27
- Docker Desktop (for local development)
- kind or k3d (for local Kubernetes clusters)

### Local Development

1. **Clone the repository:**
   ```bash
   git clone https://github.com/your-org/custom-k8s.git
   cd custom-k8s
   ```

2. **Set up a local cluster:**
   ```bash
   cd local-dev
   ./setup-local-cluster.sh local-dev kind
   ```

3. **Make your changes**

4. **Test your changes:**
   ```bash
   # For Terraform changes
   cd terraform/aws-eks
   terraform fmt
   terraform validate

   # For Ansible changes
   cd ansible
   ansible-lint roles/
   ```

## Contribution Process

### 1. Fork and Clone

1. Fork the repository on GitHub
2. Clone your fork locally
3. Add upstream remote:
   ```bash
   git remote add upstream https://github.com/your-org/custom-k8s.git
   ```

### 2. Create a Branch

```bash
git checkout -b feature/your-feature-name
```

Branch naming conventions:
- `feature/` - New features
- `fix/` - Bug fixes
- `docs/` - Documentation changes
- `refactor/` - Code refactoring
- `test/` - Test additions or modifications

### 3. Make Changes

- Write clean, readable code
- Follow existing code style and conventions
- Add comments where necessary
- Update documentation as needed

### 4. Test Your Changes

#### Terraform

```bash
cd terraform/<module>
terraform fmt -recursive
terraform validate
terraform plan
```

#### Ansible

```bash
cd ansible
ansible-lint roles/
ansible-playbook --syntax-check playbooks/*.yml
```

#### Kubernetes Manifests

```bash
kubectl apply --dry-run=client -f argocd/
```

### 5. Commit Changes

Follow [Conventional Commits](https://www.conventionalcommits.org/):

```bash
git commit -m "feat: add GCP GKE module with Workload Identity"
git commit -m "fix: correct Ansible role variable reference"
git commit -m "docs: update README with local development guide"
```

Types:
- `feat`: New feature
- `fix`: Bug fix
- `docs`: Documentation only
- `style`: Formatting changes
- `refactor`: Code restructuring
- `test`: Adding tests
- `chore`: Maintenance tasks

### 6. Push and Create Pull Request

```bash
git push origin feature/your-feature-name
```

Then create a Pull Request on GitHub with:
- Clear title and description
- Reference any related issues
- Include test results or screenshots if applicable

## Code Style Guidelines

### Terraform

- Use consistent naming: `resource_type-purpose`
- Group resources logically
- Use variables for all configurable values
- Add descriptions to all variables and outputs
- Use modules for reusable components
- Format code with `terraform fmt`

Example:
```hcl
variable "cluster_name" {
  description = "Name of the EKS cluster"
  type        = string
}

resource "aws_eks_cluster" "main" {
  name = var.cluster_name
  # ...
}
```

### Ansible

- Use YAML with 2-space indentation
- Name all tasks descriptively
- Use variables for reusable values
- Organize roles with proper structure
- Use handlers for service restarts
- Add tags to tasks for selective execution

Example:
```yaml
- name: Install Kubernetes components
  apt:
    name: "{{ item }}"
    state: present
  loop:
    - kubelet
    - kubeadm
    - kubectl
  tags: kubernetes
```

### Kubernetes Manifests

- Use declarative YAML
- Include namespace in metadata
- Add labels for organization
- Use resource limits
- Include health checks
- Add comments for complex configurations

Example:
```yaml
apiVersion: apps/v1
kind: Deployment
metadata:
  name: my-app
  namespace: production
  labels:
    app: my-app
    version: v1.0.0
```

## Documentation

- Update README.md for major changes
- Add inline comments for complex logic
- Create new documentation files in `docs/` when needed
- Include examples in documentation
- Keep documentation up-to-date with code changes

## Testing

### Before Submitting PR

1. **Terraform:**
   - `terraform fmt -recursive`
   - `terraform validate`
   - `terraform plan` (if possible)
   - Run tfsec or checkov

2. **Ansible:**
   - `ansible-lint`
   - `ansible-playbook --syntax-check`
   - Test in local environment

3. **Kubernetes:**
   - `kubectl apply --dry-run=client`
   - Validate with kubeconform or kubeval

### CI/CD

All pull requests automatically run:
- Terraform format check and validation
- Ansible linting
- Kubernetes manifest validation
- Security scanning (tfsec, checkov)

## Review Process

1. **Automated Checks:** All CI checks must pass
2. **Code Review:** At least one maintainer approval required
3. **Testing:** Changes tested in staging/dev environment
4. **Documentation:** All docs updated and reviewed
5. **Merge:** Squash and merge to main branch

## Issues and Bugs

### Reporting Issues

When reporting issues, include:
- Clear, descriptive title
- Steps to reproduce
- Expected vs actual behavior
- Environment details (OS, versions, etc.)
- Logs or error messages
- Screenshots if applicable

### Bug Fix PRs

- Reference the issue number in PR
- Include test case that reproduces the bug
- Verify fix works in test environment

## Feature Requests

- Open an issue first to discuss
- Describe use case and benefits
- Propose implementation approach
- Wait for maintainer feedback before implementing

## Security

- **Do not commit secrets** (keys, passwords, tokens)
- Use `.gitignore` for sensitive files
- Report security issues privately to maintainers
- Follow principle of least privilege
- Enable security features (encryption, RBAC, etc.)

## Communication

- Be respectful and constructive
- Use GitHub issues for bugs and features
- Use Pull Requests for code changes
- Ask questions in issue comments
- Tag maintainers when stuck

## License

By contributing, you agree that your contributions will be licensed under the MIT License.

## Questions?

If you have questions about contributing, please open an issue with the `question` label.

Thank you for contributing! 🎉
