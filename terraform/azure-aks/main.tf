locals {
  cluster_name = var.cluster_name
  common_tags = merge(
    var.common_tags,
    {
      Environment = var.environment
      ManagedBy   = "Terraform"
      Cluster     = local.cluster_name
    }
  )
}

# Data sources
data "azurerm_client_config" "current" {}

# Resource Group
resource "azurerm_resource_group" "main" {
  name     = "${local.cluster_name}-rg"
  location = var.location
  tags     = local.common_tags
}

# Virtual Network
resource "azurerm_virtual_network" "main" {
  name                = "${local.cluster_name}-vnet"
  address_space       = [var.vnet_address_space]
  location            = azurerm_resource_group.main.location
  resource_group_name = azurerm_resource_group.main.name
  tags                = local.common_tags
}

# Subnet for AKS
resource "azurerm_subnet" "aks" {
  name                 = "${local.cluster_name}-aks-subnet"
  resource_group_name  = azurerm_resource_group.main.name
  virtual_network_name = azurerm_virtual_network.main.name
  address_prefixes     = [var.aks_subnet_address_prefix]
}

# Subnet for Application Gateway (if using)
resource "azurerm_subnet" "appgw" {
  count                = var.enable_application_gateway ? 1 : 0
  name                 = "${local.cluster_name}-appgw-subnet"
  resource_group_name  = azurerm_resource_group.main.name
  virtual_network_name = azurerm_virtual_network.main.name
  address_prefixes     = [var.appgw_subnet_address_prefix]
}

# Log Analytics Workspace
resource "azurerm_log_analytics_workspace" "main" {
  name                = "${local.cluster_name}-logs"
  location            = azurerm_resource_group.main.location
  resource_group_name = azurerm_resource_group.main.name
  sku                 = "PerGB2018"
  retention_in_days   = var.log_retention_days
  tags                = local.common_tags
}

# User Assigned Identity for AKS
resource "azurerm_user_assigned_identity" "aks" {
  name                = "${local.cluster_name}-identity"
  resource_group_name = azurerm_resource_group.main.name
  location            = azurerm_resource_group.main.location
  tags                = local.common_tags
}

# Role assignment for AKS to manage network
resource "azurerm_role_assignment" "aks_network" {
  scope                = azurerm_virtual_network.main.id
  role_definition_name = "Network Contributor"
  principal_id         = azurerm_user_assigned_identity.aks.principal_id
}

# Azure Container Registry (optional)
resource "azurerm_container_registry" "main" {
  count               = var.create_acr ? 1 : 0
  name                = replace("${local.cluster_name}acr", "-", "")
  resource_group_name = azurerm_resource_group.main.name
  location            = azurerm_resource_group.main.location
  sku                 = var.acr_sku
  admin_enabled       = false

  identity {
    type         = "UserAssigned"
    identity_ids = [azurerm_user_assigned_identity.aks.id]
  }

  tags = local.common_tags
}

# Role assignment for AKS to pull from ACR
resource "azurerm_role_assignment" "aks_acr" {
  count                = var.create_acr ? 1 : 0
  scope                = azurerm_container_registry.main[0].id
  role_definition_name = "AcrPull"
  principal_id         = module.aks.kubelet_identity[0].object_id
}

# AKS Module
module "aks" {
  source  = "Azure/aks/azurerm"
  version = "~> 7.0"

  resource_group_name = azurerm_resource_group.main.name
  location            = azurerm_resource_group.main.location
  cluster_name        = local.cluster_name

  # Kubernetes version
  kubernetes_version        = var.kubernetes_version
  automatic_channel_upgrade = var.automatic_channel_upgrade

  # Network configuration
  network_plugin             = var.network_plugin
  network_policy             = var.network_policy
  vnet_subnet_id             = azurerm_subnet.aks.id
  net_profile_service_cidr   = var.service_cidr
  net_profile_dns_service_ip = var.dns_service_ip
  net_profile_pod_cidr       = var.network_plugin == "kubenet" ? var.pod_cidr : null
  load_balancer_sku          = "standard"

  # Private cluster configuration
  private_cluster_enabled = var.private_cluster_enabled

  # Identity
  identity_type = "UserAssigned"
  identity_ids  = [azurerm_user_assigned_identity.aks.id]

  # RBAC
  role_based_access_control_enabled = true
  rbac_aad                          = var.enable_aad_rbac
  rbac_aad_admin_group_object_ids   = var.aad_admin_group_object_ids
  rbac_aad_managed                  = var.enable_aad_rbac

  # Azure Policy
  azure_policy_enabled = var.enable_azure_policy

  # Monitoring - Note: Log Analytics integration should be configured separately
  # using azurerm_monitor_diagnostic_setting resource for production use

  # Enable addons
  ingress_application_gateway_enabled   = var.enable_application_gateway
  ingress_application_gateway_subnet_id = var.enable_application_gateway ? azurerm_subnet.appgw[0].id : null

  # Default node pool
  agents_pool_name             = "system"
  agents_size                  = var.system_node_size
  agents_min_count             = var.system_node_min_count
  agents_max_count             = var.system_node_max_count
  agents_count                 = null # Use autoscaling
  enable_auto_scaling          = true
  agents_availability_zones    = var.availability_zones
  agents_type                  = "VirtualMachineScaleSets"
  os_disk_size_gb              = var.system_node_disk_size
  agents_max_pods              = var.max_pods_per_node
  only_critical_addons_enabled = true

  agents_labels = {
    "nodepool" = "system"
  }

  agents_tags = local.common_tags

  # Additional node pools are defined separately below
  node_pools = {}

  tags = local.common_tags

  depends_on = [
    azurerm_role_assignment.aks_network
  ]
}

# User Node Pool
resource "azurerm_kubernetes_cluster_node_pool" "user" {
  name                  = "user"
  kubernetes_cluster_id = module.aks.aks_id
  vm_size               = var.user_node_size
  node_count            = var.user_node_count
  min_count             = var.user_node_min_count
  max_count             = var.user_node_max_count
  enable_auto_scaling   = true
  zones                 = var.availability_zones
  os_disk_size_gb       = var.user_node_disk_size
  max_pods              = var.max_pods_per_node
  vnet_subnet_id        = azurerm_subnet.aks.id

  node_labels = {
    "nodepool" = "user"
  }

  node_taints = var.user_node_taints

  tags = local.common_tags
}

# Diagnostic Settings for AKS
resource "azurerm_monitor_diagnostic_setting" "aks" {
  name                       = "${local.cluster_name}-diagnostics"
  target_resource_id         = module.aks.aks_id
  log_analytics_workspace_id = azurerm_log_analytics_workspace.main.id

  enabled_log {
    category = "kube-apiserver"
  }

  enabled_log {
    category = "kube-controller-manager"
  }

  enabled_log {
    category = "kube-scheduler"
  }

  enabled_log {
    category = "kube-audit"
  }

  enabled_log {
    category = "cluster-autoscaler"
  }

  metric {
    category = "AllMetrics"
    enabled  = true
  }
}

# Network Security Group for AKS subnet
resource "azurerm_network_security_group" "aks" {
  name                = "${local.cluster_name}-aks-nsg"
  location            = azurerm_resource_group.main.location
  resource_group_name = azurerm_resource_group.main.name
  tags                = local.common_tags
}

# Associate NSG with AKS subnet
resource "azurerm_subnet_network_security_group_association" "aks" {
  subnet_id                 = azurerm_subnet.aks.id
  network_security_group_id = azurerm_network_security_group.aks.id
}

# Key Vault for secrets (optional)
resource "azurerm_key_vault" "main" {
  count                      = var.create_key_vault ? 1 : 0
  name                       = "${local.cluster_name}-kv"
  location                   = azurerm_resource_group.main.location
  resource_group_name        = azurerm_resource_group.main.name
  tenant_id                  = data.azurerm_client_config.current.tenant_id
  sku_name                   = "standard"
  soft_delete_retention_days = 7
  purge_protection_enabled   = false

  tags = local.common_tags
}

# Key Vault access policy for AKS
resource "azurerm_key_vault_access_policy" "aks" {
  count        = var.create_key_vault ? 1 : 0
  key_vault_id = azurerm_key_vault.main[0].id
  tenant_id    = data.azurerm_client_config.current.tenant_id
  object_id    = module.aks.kubelet_identity[0].object_id

  secret_permissions = [
    "Get",
  ]

  certificate_permissions = [
    "Get",
  ]
}
