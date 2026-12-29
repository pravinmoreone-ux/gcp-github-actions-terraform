module "network" {
  source = "../modules/gcp/network"

  environment  = var.environment
  network_name = var.network_name
  subnet_cidr  = var.subnet_cidr
  region       = var.region
}

# DEMO: Intentional misconfiguration to test Checkov SARIF Code Scanning
resource "google_storage_bucket" "demo_insecure_bucket" {
  name          = "${var.project_id}-demo-test-bucket"
  location      = "US"
  force_destroy = true
  # Missing uniform_bucket_level_access = true (triggers CKV_GCP_29)
}

# Intentional violation: Missing encryption and uniform access
resource "google_storage_bucket" "unsecured_bucket" {
  name          = "test-unsecured-demo-bucket-12345"
  location      = "US"
  force_destroy = true
  # uniform_bucket_level_access is intentionally missing
}

# Test resource: triggers Checkov rule CKV_GCP_29 (missing uniform_bucket_level_access)
resource "google_storage_bucket" "test_unsecured_bucket" {
  name          = "test-demo-audit-bucket-99"
  location      = "US"
  force_destroy = true
}