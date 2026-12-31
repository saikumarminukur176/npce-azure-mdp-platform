@description('Name of the Virtual Network.')
param vnetName string

@description('Azure region for deployment.')
param location string = resourceGroup().location

@description('Address space for the Virtual Network.')
param addressPrefixes array

@description('Subnet CIDR for Private Endpoints.')
param privateEndpointSubnetPrefix string

@description('Subnet CIDR delegated to Microsoft.DevOpsInfrastructure/pools for Managed DevOps Pool agents.')
param mdpSubnetPrefix string

@description('Tags to apply to resources.')
param tags object = {}

resource mdpNsg 'Microsoft.Network/networkSecurityGroups@2024-01-01' = {
  name: 'nsg-${vnetName}-mdp'
  location: location
  tags: tags
  properties: {
    securityRules: [
      {
        name: 'AllowHttpsOutbound'
        properties: {
          priority: 100
          direction: 'Outbound'
          access: 'Allow'
          protocol: 'Tcp'
          sourcePortRange: '*'
          destinationPortRange: '443'
          sourceAddressPrefix: '*'
          destinationAddressPrefix: 'Internet'
        }
      }
      {
        name: 'AllowPrivateEndpointsOutbound'
        properties: {
          priority: 110
          direction: 'Outbound'
          access: 'Allow'
          protocol: '*'
          sourcePortRange: '*'
          destinationPortRange: '*'
          sourceAddressPrefix: mdpSubnetPrefix
          destinationAddressPrefix: privateEndpointSubnetPrefix
        }
      }
    ]
  }
}

resource peNsg 'Microsoft.Network/networkSecurityGroups@2024-01-01' = {
  name: 'nsg-${vnetName}-pe'
  location: location
  tags: tags
  properties: {
    securityRules: []
  }
}

resource vnet 'Microsoft.Network/virtualNetworks@2024-01-01' = {
  name: vnetName
  location: location
  tags: tags
  properties: {
    addressSpace: {
      addressPrefixes: addressPrefixes
    }
    subnets: [
      {
        name: 'snet-private-endpoints'
        properties: {
          addressPrefix: privateEndpointSubnetPrefix
          networkSecurityGroup: {
            id: peNsg.id
          }
          privateEndpointNetworkPolicies: 'Enabled'
        }
      }
      {
        name: 'snet-mdp-agents'
        properties: {
          addressPrefix: mdpSubnetPrefix
          networkSecurityGroup: {
            id: mdpNsg.id
          }
          delegations: [
            {
              name: 'Microsoft.DevOpsInfrastructure/pools'
              properties: {
                serviceName: 'Microsoft.DevOpsInfrastructure/pools'
              }
            }
          ]
        }
      }
    ]
  }
}

output vnetId string = vnet.id
output vnetName string = vnet.name
output privateEndpointSubnetId string = vnet.properties.subnets[0].id
output mdpSubnetId string = vnet.properties.subnets[1].id
