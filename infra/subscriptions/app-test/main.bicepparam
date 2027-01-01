using './main.bicep'

param environment = 'test'
param location = 'swedencentral'
param workloadPrefix = 'npce-app'
param vnetAddressPrefixes = [
  '10.20.0.0/16'
]
param privateEndpointSubnetPrefix = '10.20.1.0/24'
param mdpSubnetPrefix = '10.20.2.0/24'
param vmSubnetPrefix = '10.20.3.0/24'
param sqlAdminLogin = 'sqladminuser'
param sqlAdminPassword = readEnvironmentVariable('SQL_ADMIN_PASSWORD_TEST', 'ChangeMeInPipeline!123')
param storageSkuName = 'Standard_LRS'
param appServicePlanSku = 'S1'
param sqlSkuName = 'GP_S_Gen5_1'
param vmSize = 'Standard_B2ls_v2'
param vmAdminUsername = 'azureuser'
param vmSshPublicKey = readEnvironmentVariable('VM_SSH_PUBLIC_KEY_TEST', 'ChangeMeInPipeline')
