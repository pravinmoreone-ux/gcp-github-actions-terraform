module "network" {
  source = "../modules/gcp/network"

  environment  = var.environment
  network_name = var.network_name
  subnet_cidr  = var.subnet_cidr
  region       = var.region
}

resource "google_storage_bucket" "insecure_bucket" {
  name          = "test-insecure-bucket-demo"
  location      = "US"
  force_destroy = true
  # Missing uniform_bucket_level_access = true
}