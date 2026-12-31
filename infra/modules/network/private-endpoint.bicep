@description('Name of the Private Endpoint.')
param privateEndpointName string

@description('Azure region for deployment.')
param location string = resourceGroup().location

@description('Resource ID of the subnet hosting the Private Endpoint.')
param subnetId string

@description('Resource ID of the Virtual Network to link the Private DNS Zone to.')
param vnetId string

@description('Resource ID of the target PaaS resource.')
param targetResourceId string

@description('Group IDs for the private link connection (e.g., blob, sites, sqlServer).')
param groupIds array

@description('Private DNS Zone name (e.g., privatelink.blob.core.windows.net).')
param privateDnsZoneName string

@description('Tags to apply to resources.')
param tags object = {}

resource privateDnsZone 'Microsoft.Network/privateDnsZones@2020-06-01' = {
  name: privateDnsZoneName
  location: 'global'
  tags: tags
}

resource vnetLink 'Microsoft.Network/privateDnsZones/virtualNetworkLinks@2020-06-01' = {
  parent: privateDnsZone
  name: 'link-${uniqueString(vnetId, privateDnsZoneName)}'
  location: 'global'
  tags: tags
  properties: {
    registrationEnabled: false
    virtualNetwork: {
      id: vnetId
    }
  }
}

resource privateEndpoint 'Microsoft.Network/privateEndpoints@2024-01-01' = {
  name: privateEndpointName
  location: location
  tags: tags
  properties: {
    subnet: {
      id: subnetId
    }
    privateLinkServiceConnections: [
      {
        name: '${privateEndpointName}-conn'
        properties: {
          privateLinkServiceId: targetResourceId
          groupIds: groupIds
        }
      }
    ]
  }
}

resource dnsZoneGroup 'Microsoft.Network/privateEndpoints/privateDnsZoneGroups@2024-01-01' = {
  parent: privateEndpoint
  name: 'default'
  properties: {
    privateDnsZoneConfigs: [
      {
        name: replace(privateDnsZoneName, '.', '-')
        properties: {
          privateDnsZoneId: privateDnsZone.id
        }
      }
    ]
  }
}

output privateEndpointId string = privateEndpoint.id
output privateDnsZoneId string = privateDnsZone.id
