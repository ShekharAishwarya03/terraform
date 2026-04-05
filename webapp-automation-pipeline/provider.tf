terraform {
  required_version = ">= 1.0.0"
  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "4.66.0"
    }
  }
backend "azurerm" {
  resource_group_name  = "dev-rg"
  storage_account_name = "devopssa003"
  container_name       = "tfstate"
  key                  = "prod.terraform.tfstate"
}
}

provider "azurerm" {
  features {}
  subscription_id = var.sub_id
}