using './main.bicep'

param environment = 'prod'
param location = 'swedencentral'
param workloadPrefix = 'npce-app'
param vnetAddressPrefixes = [
  '10.10.0.0/16'
]
param privateEndpointSubnetPrefix = '10.10.1.0/24'
param mdpSubnetPrefix = '10.10.2.0/24'
param vmSubnetPrefix = '10.10.3.0/24'
param centralDevCenterId = '/subscriptions/921c7cb7-6a8a-4d76-aea2-e6a72e5f4f98/resourceGroups/rg-npce-devcenter/providers/Microsoft.DevCenter/devcenters/dc-npce-platform'
param sqlAdminLogin = 'sqladminuser'
param sqlAdminPassword = readEnvironmentVariable('SQL_ADMIN_PASSWORD_PROD', 'ChangeMeInPipeline!123')
param storageSkuName = 'Standard_ZRS'
param appServicePlanSku = 'S1'
param sqlSkuName = 'GP_S_Gen5_2'
param vmSize = 'Standard_D2as_v5'
param vmAdminUsername = 'azureuser'
param vmSshPublicKey = readEnvironmentVariable('VM_SSH_PUBLIC_KEY_PROD', 'ChangeMeInPipeline')
