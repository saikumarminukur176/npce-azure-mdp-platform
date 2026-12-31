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

@description('Subnet CIDR for private application Virtual Machines. Leave empty to skip creating snet-vms.')
param vmSubnetPrefix string = ''

@description('Enable baseline NSG deny rule at priority 4095 for SSH/RDP so Defender for Cloud JIT rules appear above it (NP Developer Guide Section 4.3).')
param enableBastionJitBaselineDenyRule bool = true

@description('Expected AVD source IP range for Bastion/JIT access (UK South: 10.5.3.0/26, UK West: 10.105.3.0/26). Documented for operator JIT requests.')
param avdBastionSourceCidr string = '10.5.3.0/26'

@description('Tags to apply to resources.')
param tags object = {}

var deployVmSubnet = !empty(vmSubnetPrefix)

resource mdpNsg 'Microsoft.Network/networkSecurityGroups@2024-01-01' = {
  name: 'nsg-${vnetName}-mdp'
  location: location
  tags: tags
  properties: {
    securityRules: concat(
      [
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
      ],
      deployVmSubnet
        ? [
            {
              name: 'AllowVmSshOutbound'
              properties: {
                priority: 120
                direction: 'Outbound'
                access: 'Allow'
                protocol: 'Tcp'
                sourcePortRange: '*'
                destinationPortRange: '22'
                sourceAddressPrefix: mdpSubnetPrefix
                destinationAddressPrefix: vmSubnetPrefix
              }
            }
          ]
        : []
    )
  }
}

resource vmNsg 'Microsoft.Network/networkSecurityGroups@2024-01-01' = if (deployVmSubnet) {
  name: 'nsg-${vnetName}-vm'
  location: location
  tags: tags
  properties: {
    securityRules: concat(
      [
        {
          name: 'AllowSshFromMdpAgents'
          properties: {
            priority: 100
            direction: 'Inbound'
            access: 'Allow'
            protocol: 'Tcp'
            sourcePortRange: '*'
            destinationPortRange: '22'
            sourceAddressPrefix: mdpSubnetPrefix
            destinationAddressPrefix: vmSubnetPrefix
          }
        }
      ],
      enableBastionJitBaselineDenyRule
        ? [
            {
              name: 'DenySshRdpInboundBaseline'
              properties: {
                description: 'NP baseline: Defender for Cloud JIT allows AVD range (${avdBastionSourceCidr}) above this rule.'
                priority: 4095
                direction: 'Inbound'
                access: 'Deny'
                protocol: 'Tcp'
                sourcePortRange: '*'
                destinationPortRanges: [
                  '22'
                  '3389'
                ]
                sourceAddressPrefix: '*'
                destinationAddressPrefix: vmSubnetPrefix
              }
            }
          ]
        : [],
      [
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
            sourceAddressPrefix: vmSubnetPrefix
            destinationAddressPrefix: privateEndpointSubnetPrefix
          }
        }
      ]
    )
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
    subnets: concat(
      [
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
      ],
      deployVmSubnet
        ? [
            {
              name: 'snet-vms'
              properties: {
                addressPrefix: vmSubnetPrefix
                networkSecurityGroup: {
                  id: vmNsg.id
                }
              }
            }
          ]
        : []
    )
  }
}

output vnetId string = vnet.id
output vnetName string = vnet.name
output privateEndpointSubnetId string = vnet.properties.subnets[0].id
output mdpSubnetId string = vnet.properties.subnets[1].id
output vmSubnetId string = deployVmSubnet ? vnet.properties.subnets[2].id : ''
