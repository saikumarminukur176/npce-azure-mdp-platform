targetScope = 'subscription'

@description('Azure region for deployment.')
param location string = 'westeurope'

@description('Name of the Dev Center Resource Group.')
param devCenterResourceGroupName string = 'rg-npce-devcenter'

@description('Name of the central Azure Dev Center.')
param devCenterName string = 'dc-npce-platform'

@description('Tags applied to all resources.')
param tags object = {
  ManagedBy: 'NPCE'
  Component: 'DevCenter'
}

resource devCenterRg 'Microsoft.Resources/resourceGroups@2024-03-01' = {
  name: devCenterResourceGroupName
  location: location
  tags: tags
}

module devCenter '../../modules/dev-center/main.bicep' = {
  name: 'deploy-dev-center'
  scope: devCenterRg
  params: {
    devCenterName: devCenterName
    location: location
    tags: tags
  }
}

output devCenterResourceGroupName string = devCenterRg.name
output devCenterId string = devCenter.outputs.devCenterId
output devCenterUri string = devCenter.outputs.devCenterUri
