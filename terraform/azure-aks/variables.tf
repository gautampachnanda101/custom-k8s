# General Configuration
variable "location" {
  description = "Azure region for the AKS cluster"
  type        = string
  default     = "East US"
}

variable "environment" {
  description = "Environment name (e.g., dev, staging, prod)"
  type        = string
  default     = "dev"
}

variable "cluster_name" {
  description = "Name of the AKS cluster"
  type        = string
}

variable "kubernetes_version" {
  description = "Kubernetes version for the AKS cluster"
  type        = string
  default     = "1.28"
}

variable "automatic_channel_upgrade" {
  description = "Automatic upgrade channel (patch, rapid, stable, node-image, none)"
  type        = string
  default     = "stable"
}

variable "common_tags" {
  description = "Common tags to apply to all resources"
  type        = map(string)
  default     = {}
}

# Network Configuration
variable "vnet_address_space" {
  description = "Address space for the VNet"
  type        = string
  default     = "10.0.0.0/16"
}

variable "aks_subnet_address_prefix" {
  description = "Address prefix for the AKS subnet"
  type        = string
  default     = "10.0.0.0/20"
}

variable "appgw_subnet_address_prefix" {
  description = "Address prefix for the Application Gateway subnet"
  type        = string
  default     = "10.0.16.0/24"
}

variable "network_plugin" {
  description = "Network plugin to use (azure, kubenet)"
  type        = string
  default     = "azure"
}

variable "network_policy" {
  description = "Network policy to use (azure, calico)"
  type        = string
  default     = "azure"
}

variable "service_cidr" {
  description = "CIDR for Kubernetes services"
  type        = string
  default     = "10.1.0.0/16"
}

variable "dns_service_ip" {
  description = "IP address for Kubernetes DNS service"
  type        = string
  default     = "10.1.0.10"
}

variable "pod_cidr" {
  description = "CIDR for pods (only used with kubenet)"
  type        = string
  default     = "10.244.0.0/16"
}

# Private Cluster Configuration
variable "private_cluster_enabled" {
  description = "Enable private cluster"
  type        = bool
  default     = false
}

# RBAC Configuration
variable "enable_aad_rbac" {
  description = "Enable Azure AD RBAC"
  type        = bool
  default     = true
}

variable "aad_admin_group_object_ids" {
  description = "Azure AD group object IDs for cluster admins"
  type        = list(string)
  default     = []
}

# System Node Pool Configuration
variable "system_node_size" {
  description = "VM size for system node pool"
  type        = string
  default     = "Standard_D2s_v3"
}

variable "system_node_min_count" {
  description = "Minimum number of nodes in system pool"
  type        = number
  default     = 1
}

variable "system_node_max_count" {
  description = "Maximum number of nodes in system pool"
  type        = number
  default     = 3
}

variable "system_node_disk_size" {
  description = "OS disk size in GB for system nodes"
  type        = number
  default     = 50
}

# User Node Pool Configuration
variable "user_node_size" {
  description = "VM size for user node pool"
  type        = string
  default     = "Standard_D2s_v3"
}

variable "user_node_count" {
  description = "Initial number of nodes in user pool"
  type        = number
  default     = 3
}

variable "user_node_min_count" {
  description = "Minimum number of nodes in user pool"
  type        = number
  default     = 1
}

variable "user_node_max_count" {
  description = "Maximum number of nodes in user pool"
  type        = number
  default     = 10
}

variable "user_node_disk_size" {
  description = "OS disk size in GB for user nodes"
  type        = number
  default     = 50
}

variable "user_node_taints" {
  description = "Taints for user node pool"
  type        = list(string)
  default     = []
}

variable "max_pods_per_node" {
  description = "Maximum number of pods per node"
  type        = number
  default     = 30
}

variable "availability_zones" {
  description = "Availability zones for node pools"
  type        = list(string)
  default     = ["1", "2", "3"]
}

# Azure Container Registry
variable "create_acr" {
  description = "Create Azure Container Registry"
  type        = bool
  default     = false
}

variable "acr_sku" {
  description = "SKU for Azure Container Registry"
  type        = string
  default     = "Standard"
}

# Key Vault
variable "create_key_vault" {
  description = "Create Azure Key Vault"
  type        = bool
  default     = false
}

# Monitoring and Logging
variable "log_retention_days" {
  description = "Log retention in days"
  type        = number
  default     = 30
}

# Application Gateway Ingress Controller
variable "enable_application_gateway" {
  description = "Enable Application Gateway Ingress Controller"
  type        = bool
  default     = false
}

# Azure Policy
variable "enable_azure_policy" {
  description = "Enable Azure Policy for AKS"
  type        = bool
  default     = false
}
