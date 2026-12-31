using './main.bicep'

param environment = 'dev'
param poolName = 'mdp-npce-dev'
param location = 'westeurope'
param devCenterProjectResourceId = '/subscriptions/00000000-0000-0000-0000-000000000002/resourceGroups/rg-npce-app-devcenter-project-prod/providers/Microsoft.DevCenter/projects/dcp-npce-app-prod'
param azureDevOpsOrgUrl = 'https://dev.azure.com/NPCE-ORG'
param azureDevOpsProjects = [
  'Platform'
  'Application'
]
param maximumConcurrency = 4
param agentVmSize = 'Standard_D2ads_v5'
param standbyAgentCount = 1
param vnetSubnetId = '/subscriptions/00000000-0000-0000-0000-000000000004/resourceGroups/rg-npce-app-network-dev/providers/Microsoft.Network/virtualNetworks/vnet-npce-app-dev/subnets/snet-mdp-agents'
