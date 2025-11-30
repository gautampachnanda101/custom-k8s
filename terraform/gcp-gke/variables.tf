# Project Configuration
variable "project_id" {
  description = "The GCP project ID"
  type        = string
}

variable "region" {
  description = "The GCP region for the GKE cluster"
  type        = string
  default     = "us-central1"
}

variable "environment" {
  description = "Environment name (e.g., dev, staging, prod)"
  type        = string
  default     = "dev"
}

variable "cluster_name" {
  description = "Name of the GKE cluster"
  type        = string
}

variable "kubernetes_version" {
  description = "Kubernetes version for the GKE cluster"
  type        = string
  default     = "1.28"
}

variable "release_channel" {
  description = "Release channel for GKE (RAPID, REGULAR, STABLE)"
  type        = string
  default     = "REGULAR"
}

variable "common_labels" {
  description = "Common labels to apply to all resources"
  type        = map(string)
  default     = {}
}

# Network Configuration
variable "subnet_cidr" {
  description = "CIDR block for the subnet"
  type        = string
  default     = "10.0.0.0/20"
}

variable "pods_cidr" {
  description = "CIDR block for pods"
  type        = string
  default     = "10.4.0.0/14"
}

variable "services_cidr" {
  description = "CIDR block for services"
  type        = string
  default     = "10.8.0.0/20"
}

# Private Cluster Configuration
variable "enable_private_endpoint" {
  description = "Enable private endpoint for the cluster"
  type        = bool
  default     = false
}

variable "master_ipv4_cidr_block" {
  description = "CIDR block for the master network"
  type        = string
  default     = "172.16.0.0/28"
}

variable "master_authorized_networks" {
  description = "List of master authorized networks"
  type = list(object({
    cidr_block   = string
    display_name = string
  }))
  default = [
    {
      cidr_block   = "0.0.0.0/0"
      display_name = "All"
    }
  ]
}

# Zone Configuration
variable "zones_count" {
  description = "Number of zones to use for the cluster"
  type        = number
  default     = 3
}

# Node Pool Configuration
variable "node_machine_type" {
  description = "Machine type for the node pool"
  type        = string
  default     = "n1-standard-2"
}

variable "node_min_count" {
  description = "Minimum number of nodes in the node pool"
  type        = number
  default     = 1
}

variable "node_max_count" {
  description = "Maximum number of nodes in the node pool"
  type        = number
  default     = 10
}

variable "node_initial_count" {
  description = "Initial number of nodes in the node pool"
  type        = number
  default     = 3
}

variable "node_disk_size_gb" {
  description = "Disk size in GB for nodes"
  type        = number
  default     = 50
}

variable "node_preemptible" {
  description = "Use preemptible nodes"
  type        = bool
  default     = false
}

variable "node_spot" {
  description = "Use spot instances for nodes"
  type        = bool
  default     = false
}

# Security Configuration
variable "enable_binary_authorization" {
  description = "Enable Binary Authorization for the cluster"
  type        = bool
  default     = false
}

# Monitoring Configuration
variable "enable_managed_prometheus" {
  description = "Enable Google Cloud Managed Service for Prometheus"
  type        = bool
  default     = true
}

# Maintenance Configuration
variable "maintenance_start_time" {
  description = "Start time for maintenance window (RFC3339 format)"
  type        = string
  default     = "2023-01-01T00:00:00Z"
}

# Workload Identity
variable "workload_identity_namespaces" {
  description = "List of namespaces to create Workload Identity service accounts for"
  type        = list(string)
  default     = []
}

# Firewall Configuration
variable "allow_ssh_from_internet" {
  description = "Allow SSH access from the internet"
  type        = bool
  default     = false
}

variable "ssh_source_ranges" {
  description = "Source IP ranges for SSH access"
  type        = list(string)
  default     = ["0.0.0.0/0"]
}
