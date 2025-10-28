param name string
param addsecuritygroupid string
param vnetName string
param vnetRg string
param vnetSubscription string
param peSubnetName string
param location string = resourceGroup().location
param privateNetworking bool = true
@description('CORS rules for the storage account')
param corsRules array = [
  {
    allowedOrigins: [
      '*'
    ]
    allowedMethods: [
      'GET'
      'OPTIONS'
      'POST'
      'PUT'
    ]
    allowedHeaders: [
      '*'
    ]
    exposedHeaders: [
      '*'
    ]
    maxAgeInSeconds: 120
  }
]

// -- Deploy Storage Account --

resource stg 'Microsoft.Storage/storageAccounts@2022-09-01' = {
  name: 'st${replace(name, '-', '')}srch'
  location: location
  identity: {
    type: 'SystemAssigned'
  }
  kind: 'StorageV2'
  sku: {
    name: 'Standard_LRS'
  }
  properties: {
    publicNetworkAccess: privateNetworking ? 'Disabled':'Enabled'
    minimumTlsVersion: 'TLS1_2'
    supportsHttpsTrafficOnly: true
    networkAcls: {
      bypass: 'AzureServices'
      defaultAction: 'Deny'
      ipRules: []
      virtualNetworkRules: []
    }
  }

  resource blobServices 'blobServices' = {
    name: 'default'
    properties: {
      cors: {
        corsRules: corsRules
      }
      isVersioningEnabled: true
      deleteRetentionPolicy: {
        enabled: false
      }
    }
  }
}

// -- Private Endpoint --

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
  name: 'pe-${name}-st-srch'
  scope: resourceGroup(vnetSubscription, 'rg-${name}-private-endpoints')
  params: {
    name: name
    location: location
    subnetId: sn_pe.id
    destinationId: stg.id
    groupId: 'blob'
  }
}

// -- RBAC --

// Role assignment for AI Services

resource ais 'Microsoft.CognitiveServices/accounts@2023-05-01' existing = {
  name: 'ais-${name}'
}

var stBlobDataContributorRoleId = 'ba92f5b4-2d11-453d-a403-e96b0029c9fe'

resource storageBlobDataContributorRoleAssignment 'Microsoft.Authorization/roleAssignments@2020-04-01-preview' = {
  name: guid(stg.id, ais.id, stBlobDataContributorRoleId)
  scope: stg
  properties: {
    roleDefinitionId: subscriptionResourceId('Microsoft.Authorization/roleDefinitions', stBlobDataContributorRoleId)
    principalId: ais.identity.principalId
    principalType: 'ServicePrincipal'
  }
}

// RBAC Default Foundry Project
resource project 'Microsoft.CognitiveServices/accounts@2023-05-01' existing = {
  name: 'default-project-${name}'
}

resource storageBlobDataContributorRoleAssignmentProject 'Microsoft.Authorization/roleAssignments@2020-04-01-preview' = {
  name: guid(stg.id, project.id, stBlobDataContributorRoleId)
  scope: stg
  properties: {
    roleDefinitionId: subscriptionResourceId('Microsoft.Authorization/roleDefinitions', stBlobDataContributorRoleId)
    principalId: project.identity.principalId
    principalType: 'ServicePrincipal'
  }
}

// Role assignment for developers

var storageAccountContributorRoleIdDev = '17d1049b-9a84-46fb-8f53-869881c3d3ab' // Control plane

resource storageBlobDataReaderRoleAssignmentDev 'Microsoft.Authorization/roleAssignments@2020-04-01-preview' = {
  name: guid(stg.id, addsecuritygroupid, storageAccountContributorRoleIdDev)
  scope: stg 
  properties: {
    roleDefinitionId: subscriptionResourceId('Microsoft.Authorization/roleDefinitions', storageAccountContributorRoleIdDev)
    principalId: addsecuritygroupid
    principalType: 'Group'
  }
}

var storageBlobDataContributorRoleIdDev = 'ba92f5b4-2d11-453d-a403-e96b0029c9fe' // Data Plane

resource storageBlobDataContributorRoleAssignmentDev 'Microsoft.Authorization/roleAssignments@2020-04-01-preview' = {
  name: guid(stg.id, addsecuritygroupid, storageBlobDataContributorRoleIdDev)
  scope: stg 
  properties: {
    roleDefinitionId: subscriptionResourceId('Microsoft.Authorization/roleDefinitions', storageBlobDataContributorRoleIdDev)
    principalId: addsecuritygroupid
    principalType: 'Group'
  }
}

