param name string
param addsecuritygroupid string = 'xxxxx-xxxx-xxxx-xxxx-xxxxxxxx'
param vnetName string = 'vnet-sc-sub-01'
param vnetRg string = 'rg-network-sub-01'
param vnetSubscription string = 'xxxxx-xxxx-xxxx-xxxx-xxxxxxxx'
param peSubnetName string = 'snet-ailz-private-endpoints'
param location string = resourceGroup().location
param privateNetworking bool = true
param sku string = 'S0'

// Model deployment as default
param deployments array = [
  {
    model: {
      format: 'OpenAI'
      name: 'gpt-4o-mini'
      version: '2024-07-18'
    }
    sku: {
      capacity: 100
      name: 'DataZoneStandard'
    }
  }
]

// -- Deploy Azure AI Services Account --

resource account 'Microsoft.CognitiveServices/accounts@2024-10-01' = {
  name: 'ais-${name}'
  location: location
  sku: {
    name: sku
  }
  kind: 'AIServices'
  properties: {
    customSubDomainName: 'ais-${name}'
    publicNetworkAccess: privateNetworking ? 'Disabled':'Enabled'
    disableLocalAuth: false
    restrictOutboundNetworkAccess: false
    networkAcls: {
      bypass: 'AzureServices'
      defaultAction: 'Deny'
      ipRules: []
      virtualNetworkRules: []
    }
  }
}

// Create default project
resource project 'Microsoft.CognitiveServices/accounts/projects@2025-04-01-preview' = {
  parent: account
  identity: {
    type: 'SystemAssigned'
  }
  location: location
  name: 'default-project-${name}'
  properties: {
    description: 'Default project AI Foundry ${name}'
    displayName: 'default-project-${name}'
  }
  tags: {
  }
}

// -- Deploy Private Endpoint --

// Reference the existing virtual network
resource vnet 'Microsoft.Network/virtualNetworks@2024-01-01' existing = {
  name: vnetName
  scope: resourceGroup(vnetSubscription, vnetRg)
}

// Reference the existing subnet within the virtual network
resource sn_pe 'Microsoft.Network/virtualNetworks/subnets@2024-01-01' existing = {
  parent: vnet
  name: peSubnetName
}

module pe 'pe.bicep' = {
  name: 'pe-${name}-account'
  scope: resourceGroup(vnetSubscription, 'rg-${name}-private-endpoints')
  params: {
    name: name
    location: location
    subnetId: sn_pe.id
    destinationId: account.id
    groupId: 'account'
  }
}

// -- Deploy AOAI models --

@batchSize(1)
resource model 'Microsoft.CognitiveServices/accounts/deployments@2023-05-01' = [
  for deployment in deployments: {
    name: deployment.model.name
    parent: account
    sku: {
      capacity: deployment.sku.capacity ?? 100
      name: empty(deployment.sku.name) ? 'Standard' : deployment.sku.name
    }
    properties: {
      model: {
        format: deployment.model.format
        name: deployment.model.name
        version: deployment.model.version
      }
      //raiPolicyName: contains(deployment, 'raiPolicyName') ? deployment.raiPolicyName : null
      versionUpgradeOption: 'NoAutoUpgrade'  // Always pin your dependencies
    }
  }
]


// Role assignment developers

var cognitiveServicesContributorRoleId = '25fbc0a9-bd7c-42a3-aa1a-3b75d497ee68' // Control plane

resource cognitiveServicesContributorRoleAssignment 'Microsoft.Authorization/roleAssignments@2020-04-01-preview' = {
  name: guid(account.id, addsecuritygroupid, cognitiveServicesContributorRoleId)
  scope: account
  properties: {
    roleDefinitionId: subscriptionResourceId('Microsoft.Authorization/roleDefinitions', cognitiveServicesContributorRoleId)
    principalId: addsecuritygroupid
    principalType: 'Group' // Temp
  }
}

var cognitiveServicesUserRoleDefinitionRoleId = 'a97b65f3-24c7-4388-baec-2e87135dc908' // Data plane

resource cognitiveServicesUserRoleDefinitionRoleAssignment 'Microsoft.Authorization/roleAssignments@2020-04-01-preview' = {
  name: guid(account.id, addsecuritygroupid, cognitiveServicesUserRoleDefinitionRoleId)
  scope: account
  properties: {
    roleDefinitionId: subscriptionResourceId('Microsoft.Authorization/roleDefinitions', cognitiveServicesUserRoleDefinitionRoleId)
    principalId: addsecuritygroupid
    principalType: 'Group' // Temp
  }
}

