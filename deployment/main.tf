
locals {
  geo = {
    swdn = {
      location = "swedencentral"
    }
    weu = {
      location = "westeurope"
    }
  }
}

data "azurerm_subscription" "aizl-sub" {
  subscription_id = var.ONBOARD_SUB_ID
}


locals {
  sub_logs = [
    "Administrative",
    "Security",
    "Alert",
  ]
}


resource "azurerm_monitor_diagnostic_setting" "to_sa" {
  provider           = azurerm.log
  name               = "diag-${data.azurerm_subscription.aizl-sub.display_name}-storage_account"
  target_resource_id = "/subscriptions/${var.ONBOARD_SUB_ID}"
  storage_account_id = "${var.DIAGLOGGING_TO_SA_ID}"

  dynamic "enabled_log" {
    for_each = local.sub_logs
    content {
      category = enabled_log.value
    }
  }
}


resource "azurerm_consumption_budget_subscription" "budget" {
  provider        = azurerm.onboarded
  name            = "budg-${var.ONBOARD_SUB_ID}"
  subscription_id = "/subscriptions/${var.ONBOARD_SUB_ID}"
  lifecycle {
    ignore_changes = [
      time_period
    ]
  }
  amount     = var.BUDGET
  time_grain = "Monthly"

  time_period {
    start_date = formatdate("YYYY-MM-01'T'00:00:00Z", timestamp())
    end_date   = "2035-06-01T00:00:00Z"
  }

  notification {
    enabled   = true
    threshold = 75.0
    operator  = "EqualTo"

    contact_emails = [
      var.REQUESTOR
    ]
  }

  notification {
    enabled   = true
    threshold = 100.0
    operator  = "EqualTo"
    contact_emails = [
      var.REQUESTOR
    ]
  }
}



resource "azurerm_resource_group" "core_rg" {
  provider = azurerm.onboarded
  name     = "rg-centralcoreservices"
  location = local.geo["${var.GEO}"].location

  tags = {
    admin-appid = "app-4767"
    owner-appid = lower(var.APPID)
    EnvType     = "Dev"

  }
}

resource "azurerm_monitor_action_group" "sh_action_group" {
  provider            = azurerm.onboarded
  name                = var.APPID
  resource_group_name = azurerm_resource_group.core_rg.name
  short_name          = var.APPID

  email_receiver {
    name          = var.APPID
    email_address = var.REQUESTOR
  }

  depends_on = [
    azurerm_resource_group.core_rg
  ]
  lifecycle {
    ignore_changes = [
      tags
    ]
  }
}

resource "azurerm_monitor_activity_log_alert" "sh_alert_rule" {
  provider            = azurerm.onboarded
  location            = "global"
  name                = var.APPID
  description         = "Alert for Service Health events in the subscription"
  resource_group_name = azurerm_resource_group.core_rg.name
  scopes              = ["/subscriptions/${var.ONBOARD_SUB_ID}"]
  criteria {
    category = "ServiceHealth"
  }
  action {
    action_group_id = azurerm_monitor_action_group.sh_action_group.id
  }

  depends_on = [
    azurerm_resource_group.core_rg
  ]
  lifecycle {
    ignore_changes = [
      tags
    ]
  }
}

resource "azurerm_resource_group" "rg-private-endpoints" {
  provider = azurerm.ai-flower-hub
  name     = "rg-${var.APPID}-${var.RANDOM}-private-endpoints"
  location = local.geo["${var.GEO}"].location
  lifecycle {
    ignore_changes = [
      tags
    ]
  }
}

resource "azurerm_resource_group" "rg-ai-core-infra" {
  provider = azurerm.onboarded
  name     = "rg-ai-core-infra"
  location = local.geo["${var.GEO}"].location
  lifecycle {
    ignore_changes = [
      tags
    ]
  }
}

resource "azurerm_resource_group" "rg-ai-landingzone" {
  provider = azurerm.onboarded
  name     = "rg-ai-landingzone"
  location = local.geo["${var.GEO}"].location
  lifecycle {
    ignore_changes = [
      tags
    ]
  }
}


resource "azurerm_user_assigned_identity" "ai-lz-umi" {
  provider            = azurerm.onboarded
  name                = "umi-${var.APPID}-${var.RANDOM}"
  location            = local.geo["${var.GEO}"].location
  resource_group_name = azurerm_resource_group.rg-ai-core-infra.name
  lifecycle {
    ignore_changes = [
      tags
    ]
  }
}

resource "azurerm_federated_identity_credential" "fc_ai-lz-umi_github" {
  provider = azurerm.onboarded
  audience = [
    "api://AzureADTokenExchange"
  ]
  issuer              = "https://token.actions.githubusercontent.com"
  subject             = "repo:xxxxxxx/az-ailz-${var.APPID}-${var.RANDOM}:ref:refs/heads/main" # TODO: Make repo dynamic
  parent_id           = azurerm_user_assigned_identity.ai-lz-umi.id
  name                = "fc-az-ailz-${var.APPID}-${var.RANDOM}-main"
  resource_group_name = azurerm_resource_group.rg-ai-core-infra.name
}


resource "azurerm_role_assignment" "ai-lz-umi-role-assignment" {
  provider                         = azurerm.onboarded
  scope                            = "/subscriptions/${var.ONBOARD_SUB_ID}"
  role_definition_name             = "Owner"
  principal_id                     = azurerm_user_assigned_identity.ai-lz-umi.principal_id
  skip_service_principal_aad_check = true

  depends_on = [
    azurerm_user_assigned_identity.ai-lz-umi
  ]
}

resource "azurerm_role_assignment" "ai-lz-umi-role-assignment-flower-hub-network" {
  provider                         = azurerm.ai-flower-hub
  scope                            = "/subscriptions/${var.AI_FLOWER_HUB_SUB_ID}/resourceGroups/rg-network-sub-01/providers/Microsoft.Network/virtualNetworks/vnet-sc-sub-01"
  role_definition_name             = "Network Contributor"
  principal_id                     = azurerm_user_assigned_identity.ai-lz-umi.principal_id
  skip_service_principal_aad_check = true

  depends_on = [
    azurerm_user_assigned_identity.ai-lz-umi
  ]
}

resource "azurerm_role_assignment" "ai-lz-umi-role-assignment-hub-pe-rg" {
  provider                         = azurerm.ai-flower-hub
  scope                            = azurerm_resource_group.rg-private-endpoints.id
  role_definition_name             = "Network Contributor"
  principal_id                     = azurerm_user_assigned_identity.ai-lz-umi.principal_id
  skip_service_principal_aad_check = true

  depends_on = [
    azurerm_user_assigned_identity.ai-lz-umi
  ]
}

resource "github_repository" "ailz-repo" {
  name        = "az-ailz-${var.APPID}-${var.RANDOM}"
  description = "Repository for Azure AI Landing Zone - ${var.APPID} - ${var.RANDOM}"
  auto_init   = true
  visibility = "private"
}

/*
Needs to be part of a github organization to do this

resource "github_team" "ailz-team" {
  name        = "ghtm-${var.APPID}-${var.RANDOM}-1"
  description = "AI LZ Team - ${var.APPID} - ${var.RANDOM}"
  privacy     = "closed"

  create_default_maintainer = true
}

resource "github_team_members" "ailz-team-members" {
  team_id = github_team.ailz-team.id

  members {
    username = "xxxxx"
  }
}

resource "github_team_repository" "ailz-team-repo" {
  team_id    = github_team.ailz-team.id
  repository = github_repository.ailz-repo.name
  permission = "admin"
}

*/

/*
# Add redme file to the repo
resource "github_repository_file" "readme" {
  repository          = github_repository.ailz-repo.name
  file                = "README.md"
  overwrite_on_create = true
  content = templatefile("${path.module}/templates/README.md", {
  })
}
*/

resource "github_actions_variable" "clientid" {
  repository       = github_repository.ailz-repo.name
  variable_name    = "CLIENTID"
  value            = azurerm_user_assigned_identity.ai-lz-umi.client_id
}

resource "github_actions_variable" "appname" {
  repository       = github_repository.ailz-repo.name
  variable_name    = "NAME"
  value            = "${var.APPID}-${var.RANDOM}"
}

resource "github_actions_variable" "subscriptionid" {
  repository       = github_repository.ailz-repo.name
  variable_name    = "SUBSCRIPTIONID"
  value            = var.ONBOARD_SUB_ID
}
