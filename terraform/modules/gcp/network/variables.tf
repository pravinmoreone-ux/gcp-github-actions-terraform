variable "environment" {
  description = "Target environment (dev, stage, prod)"
  type        = string
}

variable "network_name" {
  description = "VPC network name"
  type        = string
}

variable "subnet_cidr" {
  description = "Subnet IP CIDR range"
  type        = string
  default     = "10.10.0.0/24"
}

variable "region" {
  description = "GCP region"
  type        = string
  default     = "us-east1"
}
