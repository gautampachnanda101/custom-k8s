# Cluster Outputs
output "cluster_name" {
  description = "The name of the GKE cluster"
  value       = module.gke.name
}

output "cluster_id" {
  description = "The ID of the GKE cluster"
  value       = module.gke.cluster_id
}

output "cluster_endpoint" {
  description = "Endpoint for the GKE cluster"
  value       = module.gke.endpoint
  sensitive   = true
}

output "cluster_ca_certificate" {
  description = "The cluster CA certificate"
  value       = module.gke.ca_certificate
  sensitive   = true
}

output "cluster_location" {
  description = "The location of the GKE cluster"
  value       = module.gke.location
}

output "cluster_region" {
  description = "The region of the GKE cluster"
  value       = module.gke.region
}

output "cluster_zones" {
  description = "The zones of the GKE cluster"
  value       = module.gke.zones
}

output "kubernetes_version" {
  description = "The Kubernetes version of the cluster"
  value       = module.gke.master_version
}

output "release_channel" {
  description = "The release channel of the cluster"
  value       = module.gke.release_channel
}

# Network Outputs
output "network_name" {
  description = "The name of the VPC network"
  value       = google_compute_network.vpc.name
}

output "network_self_link" {
  description = "The self link of the VPC network"
  value       = google_compute_network.vpc.self_link
}

output "subnet_name" {
  description = "The name of the subnet"
  value       = google_compute_subnetwork.subnet.name
}

output "subnet_self_link" {
  description = "The self link of the subnet"
  value       = google_compute_subnetwork.subnet.self_link
}

output "subnet_cidr" {
  description = "The CIDR range of the subnet"
  value       = google_compute_subnetwork.subnet.ip_cidr_range
}

output "pods_cidr" {
  description = "The CIDR range for pods"
  value       = var.pods_cidr
}

output "services_cidr" {
  description = "The CIDR range for services"
  value       = var.services_cidr
}

# Service Account Outputs
output "node_service_account" {
  description = "The service account used by GKE nodes"
  value       = google_service_account.gke_nodes.email
}

output "workload_identity_service_accounts" {
  description = "Map of Workload Identity service accounts"
  value = {
    for ns in var.workload_identity_namespaces :
    ns => google_service_account.workload_identity[ns].email
  }
}

# Workload Identity Configuration
output "workload_identity_config" {
  description = "Workload Identity configuration for the cluster"
  value       = module.gke.identity_namespace
}

# Node Pool Outputs
output "node_pools_names" {
  description = "List of node pool names"
  value       = module.gke.node_pools_names
}

output "node_pools_versions" {
  description = "Node pool versions"
  value       = module.gke.node_pools_versions
}

# Project and Region
output "project_id" {
  description = "The GCP project ID"
  value       = var.project_id
}

output "region" {
  description = "The GCP region"
  value       = var.region
}

# Kubeconfig Command
output "configure_kubectl" {
  description = "Configure kubectl: make sure you're authenticated with GCP and run the following command"
  value       = "gcloud container clusters get-credentials ${module.gke.name} --region ${var.region} --project ${var.project_id}"
}

# Connectivity Test
output "connectivity_test" {
  description = "Test cluster connectivity"
  value       = "kubectl cluster-info"
}
