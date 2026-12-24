
variable "project_id" {
  description = "GCP project ID"
  type        = string
  default     = "qwiklabs-gcp-03-4b6bc15c1564"
}

variable "region" {
  description = "GCP region"
  type        = string
  default     = "us-central1"
}

variable "zone" {
  description = "GCP zone"
  type        = string
  default     = "us-central1-a"
}

variable "network_name" {
  description = "VPC network name"
  type        = string
  default     = "devsecops-vpc"
}
