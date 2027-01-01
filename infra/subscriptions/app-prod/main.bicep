targetScope = 'subscription'

@description('Environment short name.')
param environment string = 'prod'

@description('Azure region for deployment.')
param location string = 'westeurope'

@description('Workload prefix used in resource names.')
param workloadPrefix string = 'npce-app'

@description('VNet address space for Production.')
param vnetAddressPrefixes array = [
  '10.10.0.0/16'
]

@description('Subnet CIDR for Private Endpoints.')
param privateEndpointSubnetPrefix string = '10.10.1.0/24'

@description('Subnet CIDR delegated to Microsoft.DevOpsInfrastructure/pools.')
param mdpSubnetPrefix string = '10.10.2.0/24'

@description('Subnet CIDR for private application Virtual Machines.')
param vmSubnetPrefix string = '10.10.3.0/24'

@description('Resource ID of the central Dev Center in the NPCE Access Subscription.')
param centralDevCenterId string

@description('SQL Server administrator login.')
param sqlAdminLogin string = 'sqladminuser'

@description('SQL Server administrator password.')
@secure()
param sqlAdminPassword string

@description('Storage Account SKU.')
param storageSkuName string = 'Standard_ZRS'

@description('App Service Plan SKU.')
param appServicePlanSku string = 'P1v3'

@description('SQL Database SKU name.')
param sqlSkuName string = 'GP_S_Gen5_2'

@description('Virtual Machine SKU size.')
param vmSize string = 'Standard_D2as_v5'

@description('Administrator username for the Linux Virtual Machine.')
param vmAdminUsername string = 'azureuser'

@description('SSH public key for the Linux Virtual Machine.')
@secure()
param vmSshPublicKey string

@description('NP serviceName tag value used in Azure Policy and ADO service connection naming (ado-conn-sub-digitalservicep-p-<service>-01).')
param serviceName string = 'npceapp'

@description('Tags applied to all resources.')
param tags object = {
  ManagedBy: 'ApplicationTeam'
  Environment: 'Production'
}

var baselineTags = union(tags, {
  serviceName: serviceName
  ComplianceBaseline: 'NP-DevGuide-v1.4'
})

var suffix = uniqueString(subscription().subscriptionId, environment, workloadPrefix)
var networkRgName = 'rg-${workloadPrefix}-network-${environment}'
var appRgName = 'rg-${workloadPrefix}-app-${environment}'
var devCenterProjectRgName = 'rg-${workloadPrefix}-devcenter-project-${environment}'

resource networkRg 'Microsoft.Resources/resourceGroups@2024-03-01' = {
  name: networkRgName
  location: location
  tags: baselineTags
}

resource appRg 'Microsoft.Resources/resourceGroups@2024-03-01' = {
  name: appRgName
  location: location
  tags: baselineTags
}

resource devCenterProjectRg 'Microsoft.Resources/resourceGroups@2024-03-01' = {
  name: devCenterProjectRgName
  location: location
  tags: union(baselineTags, {
    ManagedBy: 'NPCE-And-ApplicationTeam'
  })
}

module vnet '../../modules/network/vnet.bicep' = {
  name: 'deploy-vnet-${environment}'
  scope: networkRg
  params: {
    vnetName: 'vnet-${workloadPrefix}-${environment}'
    location: location
    addressPrefixes: vnetAddressPrefixes
    privateEndpointSubnetPrefix: privateEndpointSubnetPrefix
    mdpSubnetPrefix: mdpSubnetPrefix
    vmSubnetPrefix: vmSubnetPrefix
    tags: baselineTags
  }
}

module storage '../../modules/application/storage-account.bicep' = {
  name: 'deploy-storage-${environment}'
  scope: appRg
  params: {
    storageAccountName: 'st${environment}${take(suffix, 12)}'
    location: location
    skuName: storageSkuName
    tags: baselineTags
  }
}

module webApp '../../modules/application/web-app.bicep' = {
  name: 'deploy-webapp-${environment}'
  scope: appRg
  params: {
    appServicePlanName: 'asp-${workloadPrefix}-${environment}'
    webAppName: 'app-${workloadPrefix}-${environment}-${take(suffix, 6)}'
    location: location
    skuName: appServicePlanSku
    tags: baselineTags
  }
}

module sqlDb '../../modules/application/sql-database.bicep' = {
  name: 'deploy-sql-${environment}'
  scope: appRg
  params: {
    sqlServerName: 'sql-${workloadPrefix}-${environment}-${take(suffix, 6)}'
    sqlDatabaseName: 'sqldb-${workloadPrefix}-${environment}'
    location: location
    administratorLogin: sqlAdminLogin
    administratorLoginPassword: sqlAdminPassword
    skuName: sqlSkuName
    tags: baselineTags
  }
}

module vm '../../modules/application/virtual-machine.bicep' = {
  name: 'deploy-vm-${environment}'
  scope: appRg
  params: {
    vmName: 'vm-${workloadPrefix}-${environment}'
    location: location
    subnetId: vnet.outputs.vmSubnetId
    vmSize: vmSize
    adminUsername: vmAdminUsername
    sshPublicKey: vmSshPublicKey
    tags: baselineTags
  }
}

module peStorage '../../modules/network/private-endpoint.bicep' = {
  name: 'deploy-pe-storage-${environment}'
  scope: networkRg
  params: {
    privateEndpointName: 'pe-storage-${environment}'
    location: location
    subnetId: vnet.outputs.privateEndpointSubnetId
    vnetId: vnet.outputs.vnetId
    targetResourceId: storage.outputs.storageAccountId
    groupIds: [
      'blob'
    ]
    privateDnsZoneName: 'privatelink.blob.${az.environment().suffixes.storage}'
    tags: baselineTags
  }
}

module peWebApp '../../modules/network/private-endpoint.bicep' = {
  name: 'deploy-pe-webapp-${environment}'
  scope: networkRg
  params: {
    privateEndpointName: 'pe-webapp-${environment}'
    location: location
    subnetId: vnet.outputs.privateEndpointSubnetId
    vnetId: vnet.outputs.vnetId
    targetResourceId: webApp.outputs.webAppId
    groupIds: [
      'sites'
    ]
    privateDnsZoneName: 'privatelink.azurewebsites.net'
    tags: baselineTags
  }
}

module peSql '../../modules/network/private-endpoint.bicep' = {
  name: 'deploy-pe-sql-${environment}'
  scope: networkRg
  params: {
    privateEndpointName: 'pe-sql-${environment}'
    location: location
    subnetId: vnet.outputs.privateEndpointSubnetId
    vnetId: vnet.outputs.vnetId
    targetResourceId: sqlDb.outputs.sqlServerId
    groupIds: [
      'sqlServer'
    ]
    privateDnsZoneName: 'privatelink${az.environment().suffixes.sqlServerHostname}'
    tags: baselineTags
  }
}

module devCenterProject '../../modules/dev-center-project/main.bicep' = {
  name: 'deploy-devcenter-project-${environment}'
  scope: devCenterProjectRg
  params: {
    projectName: 'dcp-${workloadPrefix}-${environment}'
    location: location
    devCenterId: centralDevCenterId
    tags: baselineTags
  }
}

module imageGallery '../../modules/image-gallery/main.bicep' = {
  name: 'deploy-image-gallery-${environment}'
  scope: devCenterProjectRg
  params: {
    galleryName: 'gal_${replace(workloadPrefix, '-', '_')}_${environment}'
    location: location
    tags: baselineTags
  }
}

output networkResourceGroupName string = networkRg.name
output appResourceGroupName string = appRg.name
output devCenterProjectResourceGroupName string = devCenterProjectRg.name
output mdpSubnetId string = vnet.outputs.mdpSubnetId
output vmSubnetId string = vnet.outputs.vmSubnetId
output vmId string = vm.outputs.vmId
output vmName string = vm.outputs.vmName
output vmPrivateIpAddress string = vm.outputs.privateIpAddress
output devCenterProjectId string = devCenterProject.outputs.devCenterProjectId
output imageGalleryId string = imageGallery.outputs.galleryId
