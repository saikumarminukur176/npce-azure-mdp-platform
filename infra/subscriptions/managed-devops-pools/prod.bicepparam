using './main.bicep'

param environment = 'prod'
param poolName = 'mdp-npce-prod'
param location = 'westeurope'
param devCenterProjectResourceId = '/subscriptions/921c7cb7-6a8a-4d76-aea2-e6a72e5f4f98/resourceGroups/rg-npce-app-devcenter-project-prod/providers/Microsoft.DevCenter/projects/dcp-npce-app-prod'
param azureDevOpsOrgUrl = 'https://dev.azure.com/NPCE-ORG'
param azureDevOpsProjects = [
  'Platform'
  'Application'
]
param maximumConcurrency = 10
param agentVmSize = 'Standard_D4ads_v5'
param standbyAgentCount = 2
param vnetSubnetId = '/subscriptions/921c7cb7-6a8a-4d76-aea2-e6a72e5f4f98/resourceGroups/rg-npce-app-network-prod/providers/Microsoft.Network/virtualNetworks/vnet-npce-app-prod/subnets/snet-mdp-agents'
