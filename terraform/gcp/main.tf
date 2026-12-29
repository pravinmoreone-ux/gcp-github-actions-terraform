module "network" {
  source = "../modules/gcp/network"

  environment  = var.environment
  network_name = var.network_name
  subnet_cidr  = var.subnet_cidr
  region       = var.region
}
