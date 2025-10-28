param name string
param location string
param subnetId string
param destinationId string
@allowed(
  [
    'account'
  ]
)
param groupId string = 'account'
var privateEndpointName = 'pe-${name}-${groupId}'

resource privateEndpoint 'Microsoft.Network/privateEndpoints@2022-05-01' = {
  name: privateEndpointName
  location: location
  properties: {
    subnet: {
      id: subnetId
    }
    privateLinkServiceConnections: [
      {
        name: privateEndpointName
        properties: {
          privateLinkServiceId: destinationId
          groupIds: [
            groupId
          ]
        }
      }
    ]
  }
}
