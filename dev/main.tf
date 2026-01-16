terraform {
  required_version = ">= 1.3.0"
  required_providers {
    google = {
      source  = "hashicorp/google"
      version = "~> 5.0"
    }
  }
}

# -----------------------------
# VARIABLES
# -----------------------------
variable "project_id" {
  description = "The GCP Project ID"
  type        = string
}

variable "region" {
  default = "us-central1"
}

variable "environment" {
  description = "Environment: dev | staging | prod"
  type        = string
  default     = "dev"
}

# -----------------------------
# PROVIDER
# -----------------------------
provider "google" {
  project = var.project_id
  region  = var.region
}

# -----------------------------
# LOCALS
# -----------------------------
locals {
  network_name = "vpc-${var.environment}"
  subnet_name  = "subnet-${var.environment}"
  cluster_name = "gke-${var.environment}"
}

# -----------------------------
# ENABLE REQUIRED APIS
# -----------------------------
resource "google_project_service" "services" {
  for_each = toset([
    "compute.googleapis.com",
    "container.googleapis.com",
  ])

  service = each.key
  project = var.project_id
  
  # Prevents services from being disabled when terraform destroy is run
  disable_on_destroy = false 
}

# -----------------------------
# VPC
# -----------------------------
resource "google_compute_network" "vpc" {
  name                    = local.network_name
  auto_create_subnetworks = false
  depends_on              = [google_project_service.services]
}

# -----------------------------
# SUBNET WITH SECONDARY RANGES
# -----------------------------
resource "google_compute_subnetwork" "subnet" {
  name          = local.subnet_name
  region        = var.region
  network       = google_compute_network.vpc.id
  ip_cidr_range = "10.10.0.0/16"

  secondary_ip_range {
    range_name    = "pods"
    ip_cidr_range = "10.20.0.0/16"
  }

  secondary_ip_range {
    range_name    = "services"
    ip_cidr_range = "10.30.0.0/20"
  }

  private_ip_google_access = true
}

# -----------------------------
# CLOUD ROUTER (Needed for Private Nodes to reach Internet)
# -----------------------------
resource "google_compute_router" "router" {
  name    = "router-${var.environment}"
  region  = var.region
  network = google_compute_network.vpc.id
}

resource "google_compute_router_nat" "nat" {
  name                               = "nat-${var.environment}"
  router                             = google_compute_router.router.name
  region                             = var.region
  nat_ip_allocate_option             = "AUTO_ONLY"
  source_subnetwork_ip_ranges_to_nat = "ALL_SUBNETWORKS_ALL_IP_RANGES"
}

# -----------------------------
# GKE AUTOPILOT CLUSTER
# -----------------------------

resource "google_container_cluster" "gke" {
  name     = local.cluster_name
  location = var.region

  # Enabling Autopilot Mode
  enable_autopilot = true

  network    = google_compute_network.vpc.name
  subnetwork = google_compute_subnetwork.subnet.name

  ip_allocation_policy {
    cluster_secondary_range_name  = "pods"
    services_secondary_range_name = "services"
  }

  # Private Cluster Configuration
  private_cluster_config {
    enable_private_nodes    = true
    enable_private_endpoint = false # Allow access to Master via Public IP (Authorized Networks)
    master_ipv4_cidr_block  = "172.16.0.0/28"
  }

  # Setting deletion_protection to true for prod, false for others
  deletion_protection = var.environment == "prod" ? false : false

  depends_on = [
    google_project_service.services
  ]
}

# -----------------------------
# OUTPUTS
# -----------------------------
output "kubernetes_cluster_name" {
  value       = google_container_cluster.gke.name
  description = "GKE Cluster Name"
}

output "kubectl_connection_command" {
  value = "gcloud container clusters get-credentials ${local.cluster_name} --region ${var.region} --project ${var.project_id}"
}