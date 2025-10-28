param name string
param addsecuritygroupid string = 'xxxxx-xxxx-xxxx-xxxx-xxxxxxxx'
param vnetName string = 'vnet-sc-sub-01'
param vnetRg string = 'rg-network-sub-01'
param vnetSubscription string = 'xxxxx-xxxx-xxxx-xxxx-xxxxxxxx'
param peSubnetName string = 'snet-ailz-private-endpoints'
param location string = resourceGroup().location

module stmodule 'storage.bicep' = {
  name: 'st-${name}-search'
  params: {
    name: name
    addsecuritygroupid: addsecuritygroupid
    vnetRg: vnetRg
    vnetName: vnetName
    peSubnetName: peSubnetName
    vnetSubscription: vnetSubscription
    location: location
  }
}

module srchmodule 'search.bicep' = {
  name: 'srch-${name}'
  params: {
    name: name
    addsecuritygroupid: addsecuritygroupid
    vnetRg: vnetRg
    vnetName: vnetName
    peSubnetName: peSubnetName
    vnetSubscription: vnetSubscription
    location: location
  }
  dependsOn: [
    stmodule
  ]
}
