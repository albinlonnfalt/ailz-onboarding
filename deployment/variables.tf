variable "resource_group_location" {
  type        = string
  default     = "swedencentral"
  description = "Location of the resource group."
}

variable "resource_group_name_prefix" {
  type        = string
  default     = "rg"
  description = "Prefix of the resource group name that's combined with a random ID so name is unique in your Azure subscription."
}

variable "LOG_SUB_ID" {
  description = "The Azure Subscription ID to use for logging."
  type        = string
}

variable "ONBOARD_SUB_ID" {
  description = "The Azure Subscription ID for onboarding subs"
  type        = string
}

variable "AI_FLOWER_HUB_SUB_ID" {
  description = "The Azure Subscription ID for flower hub subs"
  type        = string
}

variable "BUDGET" {
  default = 100
}

variable "GEO" {
  description = "The Azure region to use."
  type        = string
  default     = "swdn"
}

variable "REQUESTOR" {
    description = "The requestor of the subscription."
    type        = string
}

variable "APPID" {
  description = "The application ID."
  type        = string
}


variable "RANDOM" {
  description = "Random string to append to the subscription name."
  type        = string

}


variable "GHPAT" {
  description = "GitHub Personal Access Token."
  type        = string
}

/*
variable "TIMESTAMP" {
  description = "Timestamp for the subscription."
  type        = string

}
*/

variable "FLOWER_VNET_NAME" {
  type = string
  default = "vnet-sec-app-4767-prod-001"
  description = "VNET name for flower hub"
}

variable "DIAGLOGGING_TO_SA_ID" {
  type = string
  description = "Storage account ID for diagnostic settings. (The entier path)"
}


