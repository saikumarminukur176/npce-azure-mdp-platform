using './main.bicep'

param environment = 'prod'
param poolName = 'mdp-npce-prod'
param location = 'swedencentral'
param devCenterProjectResourceId = '/subscriptions/921c7cb7-6a8a-4d76-aea2-e6a72e5f4f98/resourceGroups/rg-npce-app-devcenter-project-prod/providers/Microsoft.DevCenter/projects/dcp-npce-app-prod'
param azureDevOpsOrgUrl = 'https://dev.azure.com/saikumarminukuri'
param azureDevOpsProjects = [
  'BicepTeam'
]
param maximumConcurrency = 2
param agentVmSize = 'Standard_D2s_v5'
param standbyAgentCount = 1
param vnetSubnetId = '/subscriptions/921c7cb7-6a8a-4d76-aea2-e6a72e5f4f98/resourceGroups/rg-npce-app-network-prod/providers/Microsoft.Network/virtualNetworks/vnet-npce-app-prod/subnets/snet-mdp-agents'
