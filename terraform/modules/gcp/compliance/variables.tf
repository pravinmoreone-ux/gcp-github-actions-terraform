variable "project_id" {
  description = "GCP Project ID"
  type        = string
}

variable "region" {
  description = "GCP Region"
  type        = string
  default     = "us-east1"
}

variable "alert_email" {
  description = "Optional email address for Cloud Monitoring security alerts"
  type        = string
  default     = ""
}
