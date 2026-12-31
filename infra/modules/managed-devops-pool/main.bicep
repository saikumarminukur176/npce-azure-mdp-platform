@description('Name of the Managed DevOps Pool.')
param poolName string

@description('Azure region for deployment.')
param location string = resourceGroup().location

@description('Resource ID of the associated Azure Dev Center Project.')
param devCenterProjectResourceId string

@description('URL of the Azure DevOps organization (e.g., https://dev.azure.com/npce-org).')
param azureDevOpsOrgUrl string

@description('List of Azure DevOps project names permitted to use this pool.')
param azureDevOpsProjects array = []

@description('Maximum number of concurrent agents running in the pool.')
@minValue(1)
@maxValue(1000)
param maximumConcurrency int = 10

@description('VM Size SKU for build agents.')
param agentVmSize string = 'Standard_D4ads_v5'

@description('Well-known OS image selection for agents.')
param osImageWellKnownImage string = 'ubuntu-22.04'

@description('Optional custom Azure Compute Gallery image version resource ID.')
param customImageResourceId string = ''

@description('OS disk storage account type for build agents.')
@allowed([
  'Standard'
  'StandardSSD'
  'Premium'
])
param osDiskStorageAccountType string = 'StandardSSD'

@description('Subnet resource ID delegated to Microsoft.DevOpsInfrastructure/pools for VNet injection.')
param vnetSubnetId string = ''

@description('Number of standby warm agents during business hours (Mon-Fri 08:00-18:00 UTC).')
param standbyAgentCount int = 2

@description('Tags to apply to the Managed DevOps Pool.')
param tags object = {}

var poolImages = empty(customImageResourceId)
  ? [
      {
        wellKnownImageName: osImageWellKnownImage
      }
    ]
  : [
      {
        resourceId: customImageResourceId
      }
    ]

resource mdpPool 'Microsoft.DevOpsInfrastructure/pools@2024-10-19' = {
  name: poolName
  location: location
  tags: tags
  properties: {
    devCenterProjectResourceId: devCenterProjectResourceId
    maximumConcurrency: maximumConcurrency
    organizationProfile: {
      kind: 'AzureDevOps'
      organizations: [
        {
          url: azureDevOpsOrgUrl
          projects: azureDevOpsProjects
        }
      ]
    }
    agentProfile: {
      kind: 'Stateless'
      resourcePredictionsProfile: {
        kind: 'Manual'
      }
      resourcePredictions: {
        timeZone: 'UTC'
        daysData: [
          {} // Sunday
          {
            '08:00:00': standbyAgentCount
            '18:00:00': 0
          } // Monday
          {
            '08:00:00': standbyAgentCount
            '18:00:00': 0
          } // Tuesday
          {
            '08:00:00': standbyAgentCount
            '18:00:00': 0
          } // Wednesday
          {
            '08:00:00': standbyAgentCount
            '18:00:00': 0
          } // Thursday
          {
            '08:00:00': standbyAgentCount
            '18:00:00': 0
          } // Friday
          {} // Saturday
        ]
      }
    }
    fabricProfile: {
      kind: 'Vmss'
      sku: {
        name: agentVmSize
      }
      images: poolImages
      storageProfile: {
        osDiskStorageAccountType: osDiskStorageAccountType
      }
      ...(empty(vnetSubnetId)
        ? {}
        : {
            networkProfile: {
              subnetId: vnetSubnetId
            }
          })
    }
  }
}

output poolResourceId string = mdpPool.id
output poolName string = mdpPool.name
