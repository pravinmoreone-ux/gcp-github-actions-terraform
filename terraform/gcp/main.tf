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
