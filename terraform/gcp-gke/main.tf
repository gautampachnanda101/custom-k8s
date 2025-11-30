locals {
  cluster_name = var.cluster_name
  common_labels = merge(
    var.common_labels,
    {
      environment = var.environment
      managed_by  = "terraform"
      cluster     = local.cluster_name
    }
  )
}

# Data sources
data "google_compute_zones" "available" {
  region = var.region
  status = "UP"
}

# VPC Network
resource "google_compute_network" "vpc" {
  name                    = "${local.cluster_name}-vpc"
  auto_create_subnetworks = false
  routing_mode            = "REGIONAL"
  project                 = var.project_id
}

# Subnet for GKE
resource "google_compute_subnetwork" "subnet" {
  name          = "${local.cluster_name}-subnet"
  ip_cidr_range = var.subnet_cidr
  region        = var.region
  network       = google_compute_network.vpc.id
  project       = var.project_id

  secondary_ip_range {
    range_name    = "pods"
    ip_cidr_range = var.pods_cidr
  }

  secondary_ip_range {
    range_name    = "services"
    ip_cidr_range = var.services_cidr
  }

  private_ip_google_access = true
}

# Cloud Router for NAT
resource "google_compute_router" "router" {
  name    = "${local.cluster_name}-router"
  region  = var.region
  network = google_compute_network.vpc.id
  project = var.project_id
}

# Cloud NAT
resource "google_compute_router_nat" "nat" {
  name                               = "${local.cluster_name}-nat"
  router                             = google_compute_router.router.name
  region                             = var.region
  nat_ip_allocate_option             = "AUTO_ONLY"
  source_subnetwork_ip_ranges_to_nat = "ALL_SUBNETWORKS_ALL_IP_RANGES"
  project                            = var.project_id

  log_config {
    enable = true
    filter = "ERRORS_ONLY"
  }
}

# Service Account for GKE nodes
resource "google_service_account" "gke_nodes" {
  account_id   = "${local.cluster_name}-nodes"
  display_name = "Service Account for GKE nodes in ${local.cluster_name}"
  project      = var.project_id
}

# IAM bindings for node service account
resource "google_project_iam_member" "gke_nodes_log_writer" {
  project = var.project_id
  role    = "roles/logging.logWriter"
  member  = "serviceAccount:${google_service_account.gke_nodes.email}"
}

resource "google_project_iam_member" "gke_nodes_metric_writer" {
  project = var.project_id
  role    = "roles/monitoring.metricWriter"
  member  = "serviceAccount:${google_service_account.gke_nodes.email}"
}

resource "google_project_iam_member" "gke_nodes_monitoring_viewer" {
  project = var.project_id
  role    = "roles/monitoring.viewer"
  member  = "serviceAccount:${google_service_account.gke_nodes.email}"
}

resource "google_project_iam_member" "gke_nodes_resource_metadata_writer" {
  project = var.project_id
  role    = "roles/stackdriver.resourceMetadata.writer"
  member  = "serviceAccount:${google_service_account.gke_nodes.email}"
}

# GKE Module
module "gke" {
  source  = "terraform-google-modules/kubernetes-engine/google//modules/private-cluster"
  version = "~> 30.0"

  project_id = var.project_id
  name       = local.cluster_name
  region     = var.region
  zones      = slice(data.google_compute_zones.available.names, 0, var.zones_count)

  network           = google_compute_network.vpc.name
  subnetwork        = google_compute_subnetwork.subnet.name
  ip_range_pods     = "pods"
  ip_range_services = "services"

  # Kubernetes version
  kubernetes_version = var.kubernetes_version
  release_channel    = var.release_channel

  # Private cluster configuration
  enable_private_endpoint = var.enable_private_endpoint
  enable_private_nodes    = true
  master_ipv4_cidr_block  = var.master_ipv4_cidr_block

  master_authorized_networks = var.master_authorized_networks

  # Cluster features
  horizontal_pod_autoscaling  = true
  http_load_balancing         = true
  network_policy              = true
  enable_binary_authorization = var.enable_binary_authorization
  enable_shielded_nodes       = true

  # Logging and monitoring
  logging_service    = "logging.googleapis.com/kubernetes"
  monitoring_service = "monitoring.googleapis.com/kubernetes"

  monitoring_enable_managed_prometheus = var.enable_managed_prometheus

  # Maintenance window
  maintenance_start_time = var.maintenance_start_time

  # Workload Identity
  identity_namespace = "${var.project_id}.svc.id.goog"

  # Resource labels
  cluster_resource_labels = local.common_labels

  # Remove default node pool
  remove_default_node_pool = true
  initial_node_count       = 1

  # Node pools
  node_pools = [
    {
      name               = "general"
      machine_type       = var.node_machine_type
      node_locations     = join(",", slice(data.google_compute_zones.available.names, 0, var.zones_count))
      min_count          = var.node_min_count
      max_count          = var.node_max_count
      local_ssd_count    = 0
      spot               = var.node_spot
      disk_size_gb       = var.node_disk_size_gb
      disk_type          = "pd-standard"
      image_type         = "COS_CONTAINERD"
      enable_gcfs        = false
      enable_gvnic       = false
      auto_repair        = true
      auto_upgrade       = true
      service_account    = google_service_account.gke_nodes.email
      preemptible        = var.node_preemptible
      initial_node_count = var.node_initial_count
    },
  ]

  node_pools_oauth_scopes = {
    all = [
      "https://www.googleapis.com/auth/cloud-platform"
    ]
  }

  node_pools_labels = {
    all = {}

    general = {
      nodepool = "general"
    }
  }

  node_pools_metadata = {
    all = {
      disable-legacy-endpoints = "true"
    }
  }

  node_pools_tags = {
    all = [
      "${local.cluster_name}-node"
    ]

    general = [
      "general-node"
    ]
  }
}

# Workload Identity bindings for common services
resource "google_service_account" "workload_identity" {
  for_each = toset(var.workload_identity_namespaces)

  account_id   = "${local.cluster_name}-${each.key}"
  display_name = "Workload Identity SA for ${each.key} namespace"
  project      = var.project_id
}

resource "google_service_account_iam_member" "workload_identity" {
  for_each = toset(var.workload_identity_namespaces)

  service_account_id = google_service_account.workload_identity[each.key].name
  role               = "roles/iam.workloadIdentityUser"
  member             = "serviceAccount:${var.project_id}.svc.id.goog[${each.key}/${each.key}]"
}

# Firewall rules
resource "google_compute_firewall" "allow_internal" {
  name    = "${local.cluster_name}-allow-internal"
  network = google_compute_network.vpc.name
  project = var.project_id

  allow {
    protocol = "tcp"
    ports    = ["0-65535"]
  }

  allow {
    protocol = "udp"
    ports    = ["0-65535"]
  }

  allow {
    protocol = "icmp"
  }

  source_ranges = [var.subnet_cidr, var.pods_cidr, var.services_cidr]
}

resource "google_compute_firewall" "allow_ssh" {
  count = var.allow_ssh_from_internet ? 1 : 0

  name    = "${local.cluster_name}-allow-ssh"
  network = google_compute_network.vpc.name
  project = var.project_id

  allow {
    protocol = "tcp"
    ports    = ["22"]
  }

  source_ranges = var.ssh_source_ranges
  target_tags   = ["${local.cluster_name}-node"]
}
