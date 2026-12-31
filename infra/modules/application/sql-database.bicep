@description('Name of the Azure SQL Server.')
param sqlServerName string

@description('Name of the Azure SQL Database.')
param sqlDatabaseName string

@description('Azure region for deployment.')
param location string = resourceGroup().location

@description('SQL Server administrator login name.')
param administratorLogin string

@description('SQL Server administrator password.')
@secure()
param administratorLoginPassword string

@description('SQL Database SKU name.')
param skuName string = 'GP_S_Gen5_1'

@description('SQL Database SKU tier.')
param skuTier string = 'GeneralPurpose'

@description('Tags to apply to resources.')
param tags object = {}

resource sqlServer 'Microsoft.Sql/servers@2023-08-01-preview' = {
  name: sqlServerName
  location: location
  tags: tags
  properties: {
    administratorLogin: administratorLogin
    administratorLoginPassword: administratorLoginPassword
    minimalTlsVersion: '1.2'
    publicNetworkAccess: 'Disabled'
  }
}

resource sqlDatabase 'Microsoft.Sql/servers/databases@2023-08-01-preview' = {
  parent: sqlServer
  name: sqlDatabaseName
  location: location
  tags: tags
  sku: {
    name: skuName
    tier: skuTier
  }
  properties: {
    autoPauseDelay: 60
    minCapacity: json('0.5')
    zoneRedundant: false
  }
}

output sqlServerId string = sqlServer.id
output sqlServerName string = sqlServer.name
output sqlDatabaseId string = sqlDatabase.id
output sqlDatabaseName string = sqlDatabase.name
