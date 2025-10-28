param name string
param addsecuritygroupid string
param location string = resourceGroup().location
param vnetSubscription string
param vnetRg string
param vnetName string
param peSubnetName string
param tags object = {}
param sku object = {
  name: 'standard'
}
param disableLocalAuth bool = false
param encryptionWithCmk object = {
  enforcement: 'Unspecified'
}
@allowed([
  'default'
  'highDensity'
])
param hostingMode string = 'default'
param networkRuleSet object = {
  bypass: 'AzureServices'
  ipRules: []
}
param partitionCount int = 1
param publicNetworkAccess string = 'disabled'
param replicaCount int = 1
@allowed([
  'disabled'
  'free'
  'standard'
])
param semanticSearch string = 'disabled'

// -- Deploy AI Search --

resource search 'Microsoft.Search/searchServices@2025-02-01-Preview' = {
  name: 'srch-${name}'
  location: location
  tags: tags
  identity: {
    type: 'SystemAssigned'
  }
  properties: {
    disableLocalAuth: disableLocalAuth
    encryptionWithCmk: encryptionWithCmk
    hostingMode: hostingMode
    networkRuleSet: networkRuleSet
    partitionCount: partitionCount
    publicNetworkAccess: publicNetworkAccess
    replicaCount: replicaCount
    semanticSearch: semanticSearch
    authOptions: {
      aadOrApiKey: {
        aadAuthFailureMode: 'http403'
      }
    }
  }
  sku: sku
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
  name: 'pe-${name}-srch'
  scope: resourceGroup(vnetSubscription, 'rg-${name}-private-endpoints')
  params: {
    name: name
    location: location
    subnetId: sn_pe.id
    destinationId: search.id
    groupId: 'searchService'
  }
}

// -- RBAC --

// Role assignment for AI Services

resource ais 'Microsoft.CognitiveServices/accounts@2023-05-01' existing = {
  name: 'ais-${name}'
}

// Role assignment for the managed identity

var openAIContributorRoleId = 'a001fd3d-188f-4b5d-821b-7da978bf7442'

resource openAIContributorRoleAssignment 'Microsoft.Authorization/roleAssignments@2020-04-01-preview' = {
  name: guid(ais.id, search.id, openAIContributorRoleId)
  scope: ais
  properties: {
    roleDefinitionId: subscriptionResourceId('Microsoft.Authorization/roleDefinitions', openAIContributorRoleId)
    principalId: search.identity.principalId
    principalType: 'ServicePrincipal'
  }
}

var indexDataReaderRoleId = '1407120a-92aa-4202-b7e9-c0e197c71c8f'

resource roleAssignment 'Microsoft.Authorization/roleAssignments@2020-04-01-preview' = {
  name: guid(search.id, ais.id, indexDataReaderRoleId)
  scope: search
  properties: {
    roleDefinitionId: subscriptionResourceId('Microsoft.Authorization/roleDefinitions', indexDataReaderRoleId)
    principalId: ais.identity.principalId
    principalType: 'ServicePrincipal'
  }
}

var srchServiceContributorRoleId = '7ca78c08-252a-4471-8644-bb5ff32d4ba0'

resource searchServiceContributorRoleAssignment 'Microsoft.Authorization/roleAssignments@2020-04-01-preview' = {
  name: guid(search.id, ais.id, srchServiceContributorRoleId)
  scope: search
  properties: {
    roleDefinitionId: subscriptionResourceId('Microsoft.Authorization/roleDefinitions', srchServiceContributorRoleId)
    principalId: ais.identity.principalId
    principalType: 'ServicePrincipal'
  }
}

// RBAC Default Foundry Project
resource project 'Microsoft.CognitiveServices/accounts@2023-05-01' existing = {
  name: 'default-project-${name}'
}

resource openAIContributorRoleAssignmentProject 'Microsoft.Authorization/roleAssignments@2020-04-01-preview' = {
  name: guid(project.id, search.id, openAIContributorRoleId)
  scope: project
  properties: {
    roleDefinitionId: subscriptionResourceId('Microsoft.Authorization/roleDefinitions', openAIContributorRoleId)
    principalId: search.identity.principalId
    principalType: 'ServicePrincipal'
  }
}

resource roleAssignmentProject 'Microsoft.Authorization/roleAssignments@2020-04-01-preview' = {
  name: guid(search.id, project.id, indexDataReaderRoleId)
  scope: search
  properties: {
    roleDefinitionId: subscriptionResourceId('Microsoft.Authorization/roleDefinitions', indexDataReaderRoleId)
    principalId: project.identity.principalId
    principalType: 'ServicePrincipal'
  }
}

resource searchServiceContributorRoleAssignmentProject 'Microsoft.Authorization/roleAssignments@2020-04-01-preview' = {
  name: guid(search.id, project.id, srchServiceContributorRoleId)
  scope: search
  properties: {
    roleDefinitionId: subscriptionResourceId('Microsoft.Authorization/roleDefinitions', srchServiceContributorRoleId)
    principalId: project.identity.principalId
    principalType: 'ServicePrincipal'
  }
}

// Assigning to blob

resource st 'Microsoft.Storage/storageAccounts@2022-09-01' existing = {
  name: 'st${replace(name, '-', '')}srch' // Following naming convention (Can instead use outputs from storage.bicep)
}

var stBlobDataReaderRoleId = '2a2b9908-6ea1-4ae2-8e65-a410df84e7d1'

resource storageBlobDataReaderRoleAssignment 'Microsoft.Authorization/roleAssignments@2020-04-01-preview' = {
  name: guid(st.id, search.id, stBlobDataReaderRoleId)
  scope: st
  properties: {
    roleDefinitionId: subscriptionResourceId('Microsoft.Authorization/roleDefinitions', stBlobDataReaderRoleId)
    principalId: search.identity.principalId
    principalType: 'ServicePrincipal'
  }
}

// Role assignment for developers

var searchIndexDataContributor = '8ebe5a00-799e-43f5-93ac-243d3dce84a7' // Data Plane

resource searchIndexDataContributorRoleAssignment 'Microsoft.Authorization/roleAssignments@2020-04-01-preview' = {
  name: guid(search.id, addsecuritygroupid, searchIndexDataContributor)
  scope: search
  properties: {
    roleDefinitionId: subscriptionResourceId('Microsoft.Authorization/roleDefinitions', searchIndexDataContributor)
    principalId: addsecuritygroupid
    principalType: 'Group'
  }
}

var searchServiceContributor = '7ca78c08-252a-4471-8644-bb5ff32d4ba0' // Control Plane

resource searchServiceContributorRoleAssignmentDev 'Microsoft.Authorization/roleAssignments@2020-04-01-preview' = {
  name: guid(search.id, addsecuritygroupid, searchServiceContributor)
  scope: search
  properties: {
    roleDefinitionId: subscriptionResourceId('Microsoft.Authorization/roleDefinitions', searchServiceContributor)
    principalId: addsecuritygroupid
    principalType: 'Group'
  }
}
