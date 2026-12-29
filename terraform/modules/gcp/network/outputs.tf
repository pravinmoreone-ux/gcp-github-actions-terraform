output "vpc_id" {
  description = "VPC Network ID"
  value       = google_compute_network.vpc.id
}

output "vpc_name" {
  description = "VPC Network Name"
  value       = google_compute_network.vpc.name
}

output "subnet_id" {
  description = "Subnetwork ID"
  value       = google_compute_subnetwork.subnet.id
}

output "subnet_cidr" {
  description = "Subnetwork CIDR"
  value       = google_compute_subnetwork.subnet.ip_cidr_range
}
