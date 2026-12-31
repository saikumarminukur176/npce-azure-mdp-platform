@description('Name of the Dev Center Project.')
param projectName string

@description('Azure region for deployment.')
param location string = resourceGroup().location

@description('Resource ID of the central Dev Center in the NPCE Access Subscription.')
param devCenterId string

@description('Description for the Dev Center Project.')
param projectDescription string = 'Dev Center Project for Managed DevOps Pools'

@description('Tags to apply to the Dev Center Project.')
param tags object = {}

resource devCenterProject 'Microsoft.DevCenter/projects@2024-02-01' = {
  name: projectName
  location: location
  tags: tags
  properties: {
    devCenterId: devCenterId
    description: projectDescription
  }
}

output devCenterProjectId string = devCenterProject.id
output devCenterProjectName string = devCenterProject.name
output devCenterProjectUri string = devCenterProject.properties.devCenterUri
