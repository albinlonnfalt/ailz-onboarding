param name string
param location string
param subnetId string
param destinationId string
@allowed(
  [
  'blob'
  'searchService'
  ]
)
param groupId string
var privateEndpointName = 'pe-${name}-${groupId}-srch'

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
