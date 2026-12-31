@description('Name of the Managed DevOps Pool.')
param poolName string

@description('Azure region for deployment.')
param location string = resourceGroup().location

@description('Resource ID of the Dev Center Project in Application Production Subscription.')
param devCenterProjectResourceId string

@description('Azure DevOps organization URL.')
param azureDevOpsOrgUrl string

@description('Azure DevOps project names permitted to use this pool.')
param azureDevOpsProjects array = [
  'Platform'
  'Application'
]

@description('Maximum concurrent build agents.')
param maximumConcurrency int = 10

@description('VM SKU size for build agents.')
param agentVmSize string = 'Standard_D4ads_v5'

@description('Number of standby warm agents during business hours.')
param standbyAgentCount int = 2

@description('Delegated subnet resource ID in the target environment Network Resource Group.')
param vnetSubnetId string

@description('Optional custom Azure Compute Gallery image version resource ID.')
param customImageResourceId string = ''

@description('Environment label for tagging.')
@allowed([
  'prod'
  'test'
  'dev'
])
param environment string

@description('Tags applied to the Managed DevOps Pool.')
param tags object = {
  ManagedBy: 'Microsoft-And-NPCE'
  Component: 'ManagedDevOpsPool'
  Environment: environment
}

module mdpPool '../../modules/managed-devops-pool/main.bicep' = {
  name: 'deploy-${poolName}'
  params: {
    poolName: poolName
    location: location
    devCenterProjectResourceId: devCenterProjectResourceId
    azureDevOpsOrgUrl: azureDevOpsOrgUrl
    azureDevOpsProjects: azureDevOpsProjects
    maximumConcurrency: maximumConcurrency
    agentVmSize: agentVmSize
    standbyAgentCount: standbyAgentCount
    vnetSubnetId: vnetSubnetId
    customImageResourceId: customImageResourceId
    tags: tags
  }
}

output poolResourceId string = mdpPool.outputs.poolResourceId
output poolName string = mdpPool.outputs.poolName
