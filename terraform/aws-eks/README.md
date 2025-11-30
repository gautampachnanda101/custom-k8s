# AWS EKS Terraform Module

Production-ready Terraform configuration for deploying Amazon EKS clusters with best practices.

## Features

- **VPC with Public and Private Subnets**: Multi-AZ VPC with proper subnet tagging for EKS
- **EKS Cluster**: Managed Kubernetes control plane with configurable version
- **Managed Node Groups**: Auto-scaling worker nodes with customizable instance types
- **Encryption**: KMS encryption for secrets at rest
- **IRSA (IAM Roles for Service Accounts)**: Pre-configured roles for:
  - EBS CSI Driver
  - AWS Load Balancer Controller
  - External DNS
- **Security**: Private endpoint access, security groups, and encryption
- **Monitoring**: CloudWatch log groups for cluster logging

## Prerequisites

- Terraform >= 1.5.0
- AWS CLI configured with appropriate credentials
- kubectl installed locally

## Quick Start

1. **Copy the example tfvars file:**
   ```bash
   cp terraform.tfvars.example terraform.tfvars
   ```

2. **Edit `terraform.tfvars` with your values:**
   - Set your desired `cluster_name`
   - Configure `aws_region`
   - Adjust VPC and node group settings
   - **Important**: Restrict `cluster_endpoint_public_access_cidrs` in production

3. **Initialize Terraform:**
   ```bash
   terraform init
   ```

4. **Plan the deployment:**
   ```bash
   terraform plan
   ```

5. **Apply the configuration:**
   ```bash
   terraform apply
   ```

6. **Configure kubectl:**
   ```bash
   aws eks --region <your-region> update-kubeconfig --name <cluster-name>
   ```

## Architecture

```
┌─────────────────────────────────────────────────────────────┐
│                        AWS Region                           │
│  ┌───────────────────────────────────────────────────────┐  │
│  │                    VPC (10.0.0.0/16)                  │  │
│  │                                                       │  │
│  │  ┌─────────────┐  ┌─────────────┐  ┌─────────────┐  │  │
│  │  │   AZ-1      │  │   AZ-2      │  │   AZ-3      │  │  │
│  │  ├─────────────┤  ├─────────────┤  ├─────────────┤  │  │
│  │  │ Public      │  │ Public      │  │ Public      │  │  │
│  │  │ Subnet      │  │ Subnet      │  │ Subnet      │  │  │
│  │  │ NAT GW      │  │ NAT GW      │  │ NAT GW      │  │  │
│  │  ├─────────────┤  ├─────────────┤  ├─────────────┤  │  │
│  │  │ Private     │  │ Private     │  │ Private     │  │  │
│  │  │ Subnet      │  │ Subnet      │  │ Subnet      │  │  │
│  │  │ EKS Nodes   │  │ EKS Nodes   │  │ EKS Nodes   │  │  │
│  │  └─────────────┘  └─────────────┘  └─────────────┘  │  │
│  │                                                       │  │
│  │  ┌─────────────────────────────────────────────────┐ │  │
│  │  │     EKS Control Plane (Managed by AWS)          │ │  │
│  │  │     - API Server                                │ │  │
│  │  │     - etcd                                      │ │  │
│  │  │     - Controller Manager                        │ │  │
│  │  │     - Scheduler                                 │ │  │
│  │  └─────────────────────────────────────────────────┘ │  │
│  └───────────────────────────────────────────────────────┘  │
└─────────────────────────────────────────────────────────────┘
```

## Important Configuration Options

### Cost Optimization

For non-production environments, consider:

```hcl
single_nat_gateway   = true        # Use single NAT gateway
node_capacity_type   = "SPOT"      # Use Spot instances
node_group_min_size  = 1           # Reduce minimum nodes
```

### Production Hardening

For production environments:

```hcl
cluster_endpoint_public_access_cidrs = ["YOUR_OFFICE_IP/32"]  # Restrict API access
single_nat_gateway                   = false                   # High availability
node_capacity_type                   = "ON_DEMAND"            # Reliability
cluster_endpoint_private_access      = true                   # Private access
```

## Post-Deployment Steps

### 1. Install AWS Load Balancer Controller

```bash
kubectl apply -f https://github.com/kubernetes-sigs/aws-load-balancer-controller/releases/download/v2.6.0/cert-manager.yaml

helm repo add eks https://aws.github.io/eks-charts
helm install aws-load-balancer-controller eks/aws-load-balancer-controller \
  -n kube-system \
  --set clusterName=<cluster-name> \
  --set serviceAccount.create=false \
  --set serviceAccount.name=aws-load-balancer-controller \
  --set region=<region>
```

### 2. Install EBS CSI Driver

The EBS CSI driver addon is automatically installed by Terraform. Verify:

```bash
kubectl get pods -n kube-system -l app.kubernetes.io/name=aws-ebs-csi-driver
```

### 3. Configure Storage Class

```bash
kubectl apply -f - <<EOF
apiVersion: storage.k8s.io/v1
kind: StorageClass
metadata:
  name: gp3
  annotations:
    storageclass.kubernetes.io/is-default-class: "true"
provisioner: ebs.csi.aws.com
parameters:
  type: gp3
  encrypted: "true"
volumeBindingMode: WaitForFirstConsumer
allowVolumeExpansion: true
EOF
```

## Outputs

After successful deployment, Terraform provides:

- `cluster_endpoint`: API server endpoint
- `cluster_name`: EKS cluster name
- `configure_kubectl`: Command to configure kubectl
- IAM role ARNs for service accounts
- VPC and subnet IDs

## Troubleshooting

### Cannot connect to cluster

1. Verify AWS credentials:
   ```bash
   aws sts get-caller-identity
   ```

2. Update kubeconfig:
   ```bash
   aws eks update-kubeconfig --region <region> --name <cluster-name>
   ```

3. Check API server endpoint access:
   ```bash
   kubectl cluster-info
   ```

### Nodes not joining cluster

1. Check node group status:
   ```bash
   aws eks describe-nodegroup --cluster-name <cluster-name> --nodegroup-name <nodegroup-name>
   ```

2. Verify security groups allow communication
3. Check CloudWatch logs for errors

## Security Considerations

- **API Access**: Restrict `cluster_endpoint_public_access_cidrs` to known IPs
- **Secrets Encryption**: KMS encryption is enabled by default
- **IRSA**: Use IAM roles for service accounts instead of node IAM roles
- **Network Policies**: Consider implementing Calico or Cilium for network policies
- **Pod Security Standards**: Enable PSS/PSA for workload isolation

## Cleanup

To destroy the infrastructure:

```bash
# First, ensure all LoadBalancer services and EBS volumes are deleted
kubectl delete svc --all --all-namespaces
kubectl delete pvc --all --all-namespaces

# Then destroy with Terraform
terraform destroy
```

## Additional Resources

- [AWS EKS Best Practices](https://aws.github.io/aws-eks-best-practices/)
- [EKS Terraform Module](https://registry.terraform.io/modules/terraform-aws-modules/eks/aws/latest)
- [VPC Terraform Module](https://registry.terraform.io/modules/terraform-aws-modules/vpc/aws/latest)
