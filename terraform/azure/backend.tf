# Azure Remote State Configuration (Azure Storage Blob)
# Uncomment once your Azure Storage Account is created:
#
# terraform {
#   backend "azurerm" {
#     resource_group_name  = "rg-terraform-state"
#     storage_account_name = "tfstateaccountname"
#     container_name       = "tfstate"
#     key                  = "azure.devsecops.tfstate"
#     use_oidc             = true
#   }
# }
