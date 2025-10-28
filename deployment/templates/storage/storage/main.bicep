param name string
param securitygroupid string = 'xxxxx-xxxx-xxxx-xxxx-xxxxxxxx'
param vnetName string = 'vnet-sc-sub-01'
param vnetRg string = 'rg-network-sub-01'
param vnetSubscription string = 'xxxxx-xxxx-xxxx-xxxx-xxxxxxxx'
param peSubnetName string = 'snet-ailz-private-endpoints'
param location string = resourceGroup().location
param privateNetworking bool = true

// -- Deploy Storage Account --

resource stg 'Microsoft.Storage/storageAccounts@2022-09-01' = {
  name: 'st${replace(name, '-', '')}'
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
  name: 'pe-${name}-st'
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

// Role assignment for developers

var storageAccountContributorRoleIdDev = '17d1049b-9a84-46fb-8f53-869881c3d3ab' // Control plane

resource storageBlobDataReaderRoleAssignmentDev 'Microsoft.Authorization/roleAssignments@2020-04-01-preview' = {
  name: guid(stg.id, securitygroupid, storageAccountContributorRoleIdDev)
  scope: stg 
  properties: {
    roleDefinitionId: subscriptionResourceId('Microsoft.Authorization/roleDefinitions', storageAccountContributorRoleIdDev)
    principalId: securitygroupid
    principalType: 'Group'
  }
}

var storageBlobDataContributorRoleIdDev = 'ba92f5b4-2d11-453d-a403-e96b0029c9fe' // Data Plane

resource storageBlobDataContributorRoleAssignmentDev 'Microsoft.Authorization/roleAssignments@2020-04-01-preview' = {
  name: guid(stg.id, securitygroupid, storageBlobDataContributorRoleIdDev)
  scope: stg 
  properties: {
    roleDefinitionId: subscriptionResourceId('Microsoft.Authorization/roleDefinitions', storageBlobDataContributorRoleIdDev)
    principalId: securitygroupid
    principalType: 'Group'
  }
}

