@description('Name of the Azure Dev Center.')
param devCenterName string

@description('Azure region for deployment.')
param location string = resourceGroup().location

@description('Tags to apply to the Dev Center.')
param tags object = {}

resource devCenter 'Microsoft.DevCenter/devcenters@2024-02-01' = {
  name: devCenterName
  location: location
  tags: tags
  identity: {
    type: 'SystemAssigned'
  }
  properties: {}
}

output devCenterId string = devCenter.id
output devCenterName string = devCenter.name
output devCenterUri string = devCenter.properties.devCenterUri
output principalId string = devCenter.identity.principalId
