# Cluster Outputs
output "cluster_name" {
  description = "The name of the AKS cluster"
  value       = module.aks.aks_name
}

output "cluster_id" {
  description = "The ID of the AKS cluster"
  value       = module.aks.aks_id
}

output "cluster_fqdn" {
  description = "FQDN of the AKS cluster"
  value       = module.aks.cluster_fqdn
}

output "cluster_portal_fqdn" {
  description = "Portal FQDN of the AKS cluster"
  value       = module.aks.cluster_portal_fqdn
}

output "kubernetes_version" {
  description = "The Kubernetes version of the cluster"
  value       = var.kubernetes_version
}

output "kube_config_raw" {
  description = "Raw kubeconfig for the AKS cluster"
  value       = module.aks.kube_config_raw
  sensitive   = true
}

output "kube_config" {
  description = "Kubeconfig for the AKS cluster (use az aks get-credentials instead)"
  value       = "Run: az aks get-credentials --resource-group ${azurerm_resource_group.main.name} --name ${module.aks.aks_name}"
  sensitive   = false
}

output "host" {
  description = "The Kubernetes cluster server host"
  value       = module.aks.host
  sensitive   = true
}

output "client_certificate" {
  description = "Base64 encoded public certificate used by clients to authenticate to the cluster"
  value       = module.aks.client_certificate
  sensitive   = true
}

output "client_key" {
  description = "Base64 encoded private key used by clients to authenticate to the cluster"
  value       = module.aks.client_key
  sensitive   = true
}

output "cluster_ca_certificate" {
  description = "Base64 encoded cluster CA certificate"
  value       = module.aks.cluster_ca_certificate
  sensitive   = true
}

# Identity Outputs
output "kubelet_identity" {
  description = "The kubelet identity of the AKS cluster"
  value       = module.aks.kubelet_identity
}

output "cluster_identity" {
  description = "The cluster identity of the AKS cluster"
  value       = azurerm_user_assigned_identity.aks
}

# Network Outputs
output "resource_group_name" {
  description = "The name of the resource group"
  value       = azurerm_resource_group.main.name
}

output "resource_group_id" {
  description = "The ID of the resource group"
  value       = azurerm_resource_group.main.id
}

output "vnet_id" {
  description = "The ID of the VNet"
  value       = azurerm_virtual_network.main.id
}

output "vnet_name" {
  description = "The name of the VNet"
  value       = azurerm_virtual_network.main.name
}

output "aks_subnet_id" {
  description = "The ID of the AKS subnet"
  value       = azurerm_subnet.aks.id
}

output "aks_subnet_name" {
  description = "The name of the AKS subnet"
  value       = azurerm_subnet.aks.name
}

output "network_security_group_id" {
  description = "The ID of the network security group"
  value       = azurerm_network_security_group.aks.id
}

# Node Pool Outputs
output "node_resource_group" {
  description = "The auto-generated resource group for AKS nodes"
  value       = module.aks.node_resource_group
}

output "system_node_pool_id" {
  description = "The ID of the system node pool"
  value       = module.aks.aks_id # Node pool is managed within the cluster
}

output "user_node_pool_id" {
  description = "The ID of the user node pool"
  value       = azurerm_kubernetes_cluster_node_pool.user.id
}

# Monitoring Outputs
output "log_analytics_workspace_id" {
  description = "The ID of the Log Analytics workspace"
  value       = azurerm_log_analytics_workspace.main.id
}

output "log_analytics_workspace_name" {
  description = "The name of the Log Analytics workspace"
  value       = azurerm_log_analytics_workspace.main.name
}

# ACR Outputs
output "acr_id" {
  description = "The ID of the Azure Container Registry"
  value       = var.create_acr ? azurerm_container_registry.main[0].id : null
}

output "acr_name" {
  description = "The name of the Azure Container Registry"
  value       = var.create_acr ? azurerm_container_registry.main[0].name : null
}

output "acr_login_server" {
  description = "The login server of the Azure Container Registry"
  value       = var.create_acr ? azurerm_container_registry.main[0].login_server : null
}

# Key Vault Outputs
output "key_vault_id" {
  description = "The ID of the Key Vault"
  value       = var.create_key_vault ? azurerm_key_vault.main[0].id : null
}

output "key_vault_name" {
  description = "The name of the Key Vault"
  value       = var.create_key_vault ? azurerm_key_vault.main[0].name : null
}

output "key_vault_uri" {
  description = "The URI of the Key Vault"
  value       = var.create_key_vault ? azurerm_key_vault.main[0].vault_uri : null
}

# Application Gateway Outputs
output "application_gateway_id" {
  description = "The ID of the Application Gateway"
  value       = var.enable_application_gateway ? module.aks.ingress_application_gateway[0].gateway_id : null
}

# Azure Location
output "location" {
  description = "The Azure location"
  value       = var.location
}

# Kubeconfig Command
output "configure_kubectl" {
  description = "Configure kubectl: run the following command to update your kubeconfig"
  value       = "az aks get-credentials --resource-group ${azurerm_resource_group.main.name} --name ${module.aks.aks_name}"
}

# Connection Test
output "test_connection" {
  description = "Test cluster connection"
  value       = "kubectl cluster-info"
}
