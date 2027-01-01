variable "resource_group_name" {
  description = "Azure Resource Group Name"
  type        = string
  default     = "rg-devsecops-prod"
}

variable "location" {
  description = "Azure Region"
  type        = string
  default     = "eastus"
}

variable "vnet_name" {
  description = "Virtual Network Name"
  type        = string
  default     = "vnet-devsecops"
}

variable "subnet_name" {
  description = "Subnet Name"
  type        = string
  default     = "snet-devsecops"
}

variable "alert_email" {
  description = "Optional email address for Azure Monitor security alerts"
  type        = string
  default     = ""
}
