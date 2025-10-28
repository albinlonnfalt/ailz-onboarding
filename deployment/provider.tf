terraform {
  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "=4.26.0"
    }
    github = {
      source  = "integrations/github"
      version = "~> 5.0"
    }
  }
  backend "azurerm" {
    resource_group_name  = "rg-logging-archiving"
    storage_account_name = "saterraformstateailz"
    container_name       = "ailz"
  }
}


provider "azurerm" {
  features {}
  subscription_id = trim(var.ONBOARD_SUB_ID, " ") //TODO: Fix this
}

provider "github" {
  token = var.GHPAT
  owner = "xxxxxx"
}

provider "azurerm" {
  alias = "log"
  features {}
  subscription_id = trim(var.LOG_SUB_ID, " ")
}

provider "azurerm" {
  alias = "onboarded"
  features {}
  subscription_id = trim(var.ONBOARD_SUB_ID, " ")
}

provider "azurerm" {
  alias = "ai-flower-hub"
  features {}
  subscription_id = trim(var.AI_FLOWER_HUB_SUB_ID, " ")
}