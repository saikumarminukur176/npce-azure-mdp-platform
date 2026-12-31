using './main.bicep'

param environment = 'prod'
param poolName = 'mdp-npce-prod'
param location = 'westeurope'
param devCenterProjectResourceId = '/subscriptions/00000000-0000-0000-0000-000000000002/resourceGroups/rg-npce-app-devcenter-project-prod/providers/Microsoft.DevCenter/projects/dcp-npce-app-prod'
param azureDevOpsOrgUrl = 'https://dev.azure.com/NPCE-ORG'
param azureDevOpsProjects = [
  'Platform'
  'Application'
]
param maximumConcurrency = 10
param agentVmSize = 'Standard_D4ads_v5'
param standbyAgentCount = 2
param vnetSubnetId = '/subscriptions/00000000-0000-0000-0000-000000000002/resourceGroups/rg-npce-app-network-prod/providers/Microsoft.Network/virtualNetworks/vnet-npce-app-prod/subnets/snet-mdp-agents'
