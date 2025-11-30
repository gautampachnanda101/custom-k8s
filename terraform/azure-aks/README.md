# Azure AKS Terraform Module

Production-ready Terraform configuration for deploying Azure Kubernetes Service (AKS) clusters with best practices.

## Features

- **Virtual Network**: Custom VNet with dedicated subnets for AKS and Application Gateway
- **Multi-Zone Deployment**: High availability across availability zones
- **Managed Identity**: User-assigned managed identity for secure Azure resource access
- **Dual Node Pools**:
  - System node pool for critical system pods
  - User node pool for application workloads
- **Azure AD Integration**: RBAC with Azure Active Directory
- **Container Registry**: Optional Azure Container Registry (ACR) integration
- **Monitoring**: Azure Monitor and Log Analytics integration
- **Network Security**: Network Security Groups and Network Policies
- **Auto-scaling**: Cluster autoscaler enabled
- **Application Gateway**: Optional Application Gateway Ingress Controller (AGIC)
- **Key Vault**: Optional Azure Key Vault for secrets management

## Prerequisites

- Terraform >= 1.5.0
- Azure CLI installed and authenticated
- kubectl installed locally
- Appropriate Azure permissions to create resources

## Quick Start

1. **Login to Azure:**
   ```bash
   az login
   az account set --subscription <subscription-id>
   ```

2. **Copy the example tfvars file:**
   ```bash
   cp terraform.tfvars.example terraform.tfvars
   ```

3. **Edit `terraform.tfvars` with your values:**
   - Set your desired `cluster_name`
   - Configure `location`
   - Adjust network, node pool, and feature settings
   - **Important**: Configure `aad_admin_group_object_ids` for admin access

4. **Initialize Terraform:**
   ```bash
   terraform init
   ```

5. **Plan the deployment:**
   ```bash
   terraform plan
   ```

6. **Apply the configuration:**
   ```bash
   terraform apply
   ```

7. **Configure kubectl:**
   ```bash
   az aks get-credentials --resource-group <rg-name> --name <cluster-name>
   ```

## Architecture

```
┌─────────────────────────────────────────────────────────────┐
│                     Azure Region                             │
│  ┌───────────────────────────────────────────────────────┐  │
│  │           Resource Group                              │  │
│  │                                                       │  │
│  │  ┌─────────────────────────────────────────────────┐ │  │
│  │  │     Virtual Network (10.0.0.0/16)               │ │  │
│  │  │                                                  │ │  │
│  │  │  ┌────────────────────────────────────────────┐ │ │  │
│  │  │  │   AKS Subnet (10.0.0.0/20)                 │ │ │  │
│  │  │  │                                            │ │ │  │
│  │  │  │  ┌──────┐  ┌──────┐  ┌──────┐             │ │ │  │
│  │  │  │  │ AZ-1 │  │ AZ-2 │  │ AZ-3 │             │ │ │  │
│  │  │  │  │Sys+  │  │Sys+  │  │Sys+  │             │ │ │  │
│  │  │  │  │User  │  │User  │  │User  │             │ │ │  │
│  │  │  │  │Nodes │  │Nodes │  │Nodes │             │ │ │  │
│  │  │  │  └──────┘  └──────┘  └──────┘             │ │ │  │
│  │  │  └────────────────────────────────────────────┘ │ │  │
│  │  │                                                  │ │  │
│  │  │  ┌────────────────────────────────────────────┐ │ │  │
│  │  │  │   AppGW Subnet (10.0.16.0/24) [Optional]  │ │ │  │
│  │  │  └────────────────────────────────────────────┘ │ │  │
│  │  └─────────────────────────────────────────────────┘ │  │
│  │                                                       │  │
│  │  ┌─────────────────────────────────────────────────┐ │  │
│  │  │  AKS Control Plane (Managed by Azure)           │ │  │
│  │  └─────────────────────────────────────────────────┘ │  │
│  │                                                       │  │
│  │  ┌──────────────┐  ┌──────────────┐                 │  │
│  │  │    ACR       │  │  Key Vault   │ [Optional]      │  │
│  │  └──────────────┘  └──────────────┘                 │  │
│  │                                                       │  │
│  │  ┌─────────────────────────────────────────────────┐ │  │
│  │  │  Log Analytics Workspace                        │ │  │
│  │  └─────────────────────────────────────────────────┘ │  │
│  └───────────────────────────────────────────────────────┘  │
└─────────────────────────────────────────────────────────────┘
```

## Node Pool Strategy

This configuration uses two node pools:

### System Node Pool
- **Purpose**: Critical system pods (CoreDNS, metrics-server, etc.)
- **Taint**: `CriticalAddonsOnly=true:NoSchedule` (automatic)
- **Configuration**: Smaller, more stable sizing

### User Node Pool
- **Purpose**: Application workloads
- **Taint**: Configurable via `user_node_taints`
- **Configuration**: Larger, auto-scaling for application demand

## Important Configuration Options

### Cost Optimization

For non-production environments:

```hcl
system_node_size      = "Standard_B2s"    # Burstable VMs
user_node_size        = "Standard_B2s"    # Burstable VMs
user_node_min_count   = 1                 # Minimal nodes
availability_zones    = ["1"]             # Single zone
automatic_channel_upgrade = "rapid"       # Latest features
create_acr            = false             # Skip ACR
enable_application_gateway = false        # Skip App Gateway
```

### Production Hardening

For production environments:

```hcl
private_cluster_enabled = true            # Private API endpoint
system_node_size        = "Standard_D4s_v3"
user_node_size          = "Standard_D4s_v3"
availability_zones      = ["1", "2", "3"] # Multi-zone HA
enable_aad_rbac         = true            # AAD integration
enable_azure_policy     = true            # Policy enforcement
create_acr              = true            # Private registry
network_policy          = "azure"         # Network segmentation
automatic_channel_upgrade = "stable"      # Stable releases
```

## Azure AD RBAC Setup

### 1. Find Your AAD Group Object ID

```bash
az ad group list --display-name "Kubernetes Admins" --query '[].id' -o tsv
```

### 2. Add to terraform.tfvars

```hcl
aad_admin_group_object_ids = ["<group-object-id>"]
```

### 3. Access Cluster

Members of the AAD group can access the cluster:

```bash
az aks get-credentials --resource-group <rg> --name <cluster> --admin
kubectl get nodes
```

## Network Plugins

### Azure CNI (Recommended for Production)

```hcl
network_plugin = "azure"
```

**Pros:**
- Pods get VNet IPs
- Direct pod connectivity
- Better performance

**Cons:**
- Consumes more IP addresses
- Requires larger subnet

### Kubenet (Cost-effective)

```hcl
network_plugin = "kubenet"
```

**Pros:**
- Fewer IP addresses needed
- Smaller subnet requirements

**Cons:**
- Pod IPs are NAT'd
- Slightly lower performance

## Post-Deployment Steps

### 1. Verify Cluster

```bash
kubectl get nodes
kubectl get pods -A
kubectl cluster-info
```

### 2. Install Ingress Controller (if not using AGIC)

```bash
helm repo add ingress-nginx https://kubernetes.github.io/ingress-nginx
helm install ingress-nginx ingress-nginx/ingress-nginx \
  --namespace ingress-nginx \
  --create-namespace \
  --set controller.service.annotations."service\.beta\.kubernetes\.io/azure-load-balancer-health-probe-request-path"=/healthz
```

### 3. Configure Storage

AKS comes with default storage classes:

```bash
kubectl get storageclass
```

Available classes:
- `default` - Standard HDD
- `managed-csi` - Standard SSD
- `managed-csi-premium` - Premium SSD

### 4. Setup ACR Integration (if created)

```bash
# ACR is automatically configured via managed identity
# To push images:
az acr login --name <acr-name>
docker tag myapp:latest <acr-name>.azurecr.io/myapp:latest
docker push <acr-name>.azurecr.io/myapp:latest
```

### 5. Configure Key Vault (if created)

Install the Secrets Store CSI Driver:

```bash
helm repo add csi-secrets-store-provider-azure https://azure.github.io/secrets-store-csi-driver-provider-azure/charts
helm install csi csi-secrets-store-provider-azure/csi-secrets-store-provider-azure
```

## Troubleshooting

### Cannot connect to cluster

1. **Verify Azure authentication:**
   ```bash
   az account show
   ```

2. **Get credentials:**
   ```bash
   az aks get-credentials --resource-group <rg> --name <cluster> --overwrite-existing
   ```

3. **For AAD clusters, use --admin for emergency access:**
   ```bash
   az aks get-credentials --resource-group <rg> --name <cluster> --admin
   ```

### Nodes not ready

1. **Check node status:**
   ```bash
   kubectl describe nodes
   ```

2. **View node logs:**
   ```bash
   az aks show -g <rg> -n <cluster> --query nodeResourceGroup -o tsv
   # Then check VM scale sets in that resource group
   ```

### Permission issues

```bash
# Check your AAD permissions
kubectl auth can-i get pods --all-namespaces

# If you're a cluster admin but can't access, reset credentials
az aks get-credentials --resource-group <rg> --name <cluster> --admin --overwrite-existing
```

## Security Considerations

- **AAD Integration**: Use Azure AD for authentication and RBAC
- **Private Cluster**: Enable for production to restrict API access
- **Network Policy**: Use Azure Network Policy or Calico
- **Managed Identity**: Avoid service principals, use managed identities
- **Pod Security**: Implement Pod Security Standards
- **Azure Policy**: Enable for compliance and governance
- **Key Vault**: Store secrets in Azure Key Vault, not Kubernetes secrets
- **ACR**: Use private container registry

## Cleanup

To destroy the infrastructure:

```bash
# Delete any LoadBalancer services and PVCs first
kubectl delete svc --all --all-namespaces
kubectl delete pvc --all --all-namespaces

# Wait a few minutes for Azure resources to be cleaned up
# Then destroy with Terraform
terraform destroy
```

**Note**: Sometimes Azure doesn't clean up the automatically created resource group. If terraform destroy fails, manually delete the node resource group from Azure portal.

## Cost Optimization Tips

1. **Use Burstable VMs**: `Standard_B2s` for dev/test
2. **Single AZ**: For non-production environments
3. **Cluster Autoscaler**: Scale down during off-hours
4. **Reserved Instances**: For production workloads
5. **Spot Instances**: For fault-tolerant workloads
6. **Right-size nodes**: Start small, scale as needed

## Additional Resources

- [AKS Best Practices](https://docs.microsoft.com/en-us/azure/aks/best-practices)
- [AKS Terraform Module](https://registry.terraform.io/modules/Azure/aks/azurerm/latest)
- [Azure AD Workload Identity](https://azure.github.io/azure-workload-identity/)
- [Application Gateway Ingress Controller](https://azure.github.io/application-gateway-kubernetes-ingress/)
