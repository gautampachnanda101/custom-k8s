# GCP GKE Terraform Module

Production-ready Terraform configuration for deploying Google Kubernetes Engine (GKE) clusters with best practices.

## Features

- **VPC Network**: Custom VPC with dedicated subnet and secondary IP ranges
- **Private GKE Cluster**: Option for private control plane and nodes
- **Regional Cluster**: Multi-zonal deployment for high availability
- **Workload Identity**: GCP's recommended way to access Google Cloud APIs
- **Managed Prometheus**: Integrated monitoring with Google Cloud Managed Service for Prometheus
- **Auto-scaling**: Horizontal Pod Autoscaling and Cluster Autoscaling enabled
- **Network Policy**: Network policy enforcement enabled
- **Shielded Nodes**: Enhanced security with Shielded GKE nodes
- **Cloud NAT**: Outbound internet access for private nodes

## Prerequisites

- Terraform >= 1.5.0
- gcloud CLI installed and authenticated
- kubectl installed locally
- GCP Project with required APIs enabled:
  - Kubernetes Engine API
  - Compute Engine API
  - Cloud Resource Manager API

## Quick Start

1. **Enable required GCP APIs:**
   ```bash
   gcloud services enable container.googleapis.com \
     compute.googleapis.com \
     cloudresourcemanager.googleapis.com
   ```

2. **Copy the example tfvars file:**
   ```bash
   cp terraform.tfvars.example terraform.tfvars
   ```

3. **Edit `terraform.tfvars` with your values:**
   - Set your `project_id`
   - Configure `cluster_name`
   - Choose your `region`
   - Adjust node pool and network settings
   - **Important**: Restrict `master_authorized_networks` in production

4. **Authenticate with GCP:**
   ```bash
   gcloud auth application-default login
   ```

5. **Initialize Terraform:**
   ```bash
   terraform init
   ```

6. **Plan the deployment:**
   ```bash
   terraform plan
   ```

7. **Apply the configuration:**
   ```bash
   terraform apply
   ```

8. **Configure kubectl:**
   ```bash
   gcloud container clusters get-credentials <cluster-name> --region <region> --project <project-id>
   ```

## Architecture

```
┌─────────────────────────────────────────────────────────────┐
│                      GCP Region                              │
│  ┌───────────────────────────────────────────────────────┐  │
│  │              VPC Network (10.0.0.0/20)                │  │
│  │                                                       │  │
│  │  ┌───────────────────────────────────────────────┐   │  │
│  │  │              Subnet (10.0.0.0/20)             │   │  │
│  │  │  - Primary: 10.0.0.0/20                       │   │  │
│  │  │  - Pods: 10.4.0.0/14                          │   │  │
│  │  │  - Services: 10.8.0.0/20                      │   │  │
│  │  │                                               │   │  │
│  │  │  ┌──────────┐  ┌──────────┐  ┌──────────┐   │   │  │
│  │  │  │  Zone-A  │  │  Zone-B  │  │  Zone-C  │   │   │  │
│  │  │  │  Nodes   │  │  Nodes   │  │  Nodes   │   │   │  │
│  │  │  └──────────┘  └──────────┘  └──────────┘   │   │  │
│  │  └───────────────────────────────────────────────┘   │  │
│  │                                                       │  │
│  │  ┌───────────────────────────────────────────────┐   │  │
│  │  │  GKE Control Plane (Managed by Google)        │   │  │
│  │  │  - API Server                                 │   │  │
│  │  │  - etcd                                       │   │  │
│  │  │  - Controller Manager                         │   │  │
│  │  │  - Scheduler                                  │   │  │
│  │  └───────────────────────────────────────────────┘   │  │
│  │                                                       │  │
│  │  ┌───────────────────────────────────────────────┐   │  │
│  │  │            Cloud Router + NAT                 │   │  │
│  │  └───────────────────────────────────────────────┘   │  │
│  └───────────────────────────────────────────────────────┘  │
└─────────────────────────────────────────────────────────────┘
```

## Important Configuration Options

### Cost Optimization

For non-production environments:

```hcl
node_preemptible   = true          # Use preemptible VMs
node_spot          = true           # Use Spot VMs
node_min_count     = 1              # Reduce minimum nodes
zones_count        = 1              # Single zone for dev
release_channel    = "RAPID"        # Get latest features
```

### Production Hardening

For production environments:

```hcl
enable_private_endpoint = true      # Fully private control plane
master_authorized_networks = [      # Restrict API access
  {
    cidr_block   = "YOUR_OFFICE_IP/32"
    display_name = "Office"
  }
]
enable_binary_authorization = true   # Enforce image signing
node_preemptible           = false  # Use regular VMs
zones_count                = 3       # Multi-zone HA
release_channel            = "REGULAR" # Stable releases
```

## Workload Identity Setup

Workload Identity is the recommended way for pods to access Google Cloud APIs.

### 1. Enable for Namespace

Add namespace to `workload_identity_namespaces`:

```hcl
workload_identity_namespaces = ["cert-manager", "external-dns"]
```

### 2. Annotate Kubernetes Service Account

```bash
kubectl annotate serviceaccount cert-manager \
  -n cert-manager \
  iam.gke.io/gcp-service-account=my-gke-cluster-cert-manager@PROJECT_ID.iam.gserviceaccount.com
```

### 3. Grant IAM Permissions

```bash
gcloud projects add-iam-policy-binding PROJECT_ID \
  --member="serviceAccount:my-gke-cluster-cert-manager@PROJECT_ID.iam.gserviceaccount.com" \
  --role="roles/dns.admin"
```

## Post-Deployment Steps

### 1. Verify Cluster

```bash
kubectl cluster-info
kubectl get nodes
kubectl get pods -A
```

### 2. Install Ingress Controller (optional)

```bash
kubectl apply -f https://raw.githubusercontent.com/kubernetes/ingress-nginx/controller-v1.8.2/deploy/static/provider/cloud/deploy.yaml
```

### 3. Setup Storage Class

GKE comes with a default storage class using Compute Engine Persistent Disks:

```bash
kubectl get storageclass
```

### 4. Configure Monitoring (if Managed Prometheus is enabled)

```bash
# Managed Prometheus is automatically configured
kubectl get pods -n gke-system
```

## Network Policy Example

Network policies are enabled by default. Example policy:

```yaml
apiVersion: networking.k8s.io/v1
kind: NetworkPolicy
metadata:
  name: deny-all-ingress
  namespace: production
spec:
  podSelector: {}
  policyTypes:
  - Ingress
```

## Troubleshooting

### Cannot connect to cluster

1. **Verify GCP authentication:**
   ```bash
   gcloud auth list
   gcloud config get-value project
   ```

2. **Update kubeconfig:**
   ```bash
   gcloud container clusters get-credentials CLUSTER_NAME --region REGION
   ```

3. **Check master authorized networks:**
   - Ensure your IP is in `master_authorized_networks`
   - Or set to `0.0.0.0/0` for testing (not recommended for production)

### Nodes not ready

1. **Check node pool status:**
   ```bash
   gcloud container node-pools list --cluster CLUSTER_NAME --region REGION
   ```

2. **View logs:**
   ```bash
   gcloud logging read "resource.type=k8s_cluster" --limit 50
   ```

### Quota exceeded

```bash
gcloud compute project-info describe --project PROJECT_ID
```

Request quota increase if needed through GCP Console.

## Security Considerations

- **Master Authorized Networks**: Always restrict in production
- **Private Cluster**: Enable `enable_private_endpoint = true` for production
- **Workload Identity**: Use instead of service account keys
- **Binary Authorization**: Enable for image signature verification
- **Shielded Nodes**: Enabled by default
- **Network Policies**: Use to restrict pod-to-pod communication
- **Pod Security Standards**: Implement PSS for workload isolation

## Cleanup

To destroy the infrastructure:

```bash
# First, delete any LoadBalancer services and PVCs
kubectl delete svc --all --all-namespaces
kubectl delete pvc --all --all-namespaces

# Wait for resources to be cleaned up, then destroy with Terraform
terraform destroy
```

## Cost Optimization Tips

1. **Use Preemptible/Spot VMs**: Save up to 80% on compute costs
2. **Right-size nodes**: Use `e2-medium` or `e2-small` for dev
3. **Enable cluster autoscaler**: Scale down during off-hours
4. **Use single NAT gateway**: For non-production environments
5. **Regional vs Zonal**: Use zonal clusters for dev/test

## Additional Resources

- [GKE Best Practices](https://cloud.google.com/kubernetes-engine/docs/best-practices)
- [Workload Identity Guide](https://cloud.google.com/kubernetes-engine/docs/how-to/workload-identity)
- [GKE Terraform Module](https://registry.terraform.io/modules/terraform-google-modules/kubernetes-engine/google/latest)
- [GCP VPC Documentation](https://cloud.google.com/vpc/docs)
