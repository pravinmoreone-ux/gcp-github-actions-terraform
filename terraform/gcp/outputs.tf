output "vpc_id" {
  description = "VPC ID"
  value       = module.network.vpc_id
}

output "vpc_name" {
  description = "VPC Name"
  value       = module.network.vpc_name
}

output "subnet_id" {
  description = "Subnet ID"
  value       = module.network.subnet_id
}

output "subnet_cidr" {
  description = "Subnet CIDR"
  value       = module.network.subnet_cidr
}
