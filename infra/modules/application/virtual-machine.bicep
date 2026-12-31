@description('Name of the Virtual Machine.')
param vmName string

@description('Azure region for deployment.')
param location string = resourceGroup().location

@description('Resource ID of the subnet to attach the VM network interface to.')
param subnetId string

@description('VM SKU size.')
param vmSize string = 'Standard_B2als_v2'

@description('Administrator username for the Linux VM.')
param adminUsername string = 'azureuser'

@description('SSH public key for administrator authentication.')
@secure()
param sshPublicKey string

@description('OS disk size in GB.')
@minValue(30)
@maxValue(4095)
param osDiskSizeGb int = 30

@description('OS disk storage account type.')
@allowed([
  'Standard_LRS'
  'StandardSSD_LRS'
  'Premium_LRS'
])
param osDiskType string = 'StandardSSD_LRS'

@description('Ubuntu image publisher.')
param imagePublisher string = 'Canonical'

@description('Ubuntu image offer.')
param imageOffer string = '0001-com-ubuntu-server-jammy'

@description('Ubuntu image SKU.')
param imageSku string = '22_04-lts-gen2'

@description('Ubuntu image version.')
param imageVersion string = 'latest'

@description('Enable managed boot diagnostics.')
param enableBootDiagnostics bool = true

@description('Tags to apply to resources.')
param tags object = {}

var nicName = 'nic-${vmName}'
var osDiskName = 'osdisk-${vmName}'

resource nic 'Microsoft.Network/networkInterfaces@2024-01-01' = {
  name: nicName
  location: location
  tags: tags
  properties: {
    ipConfigurations: [
      {
        name: 'ipconfig1'
        properties: {
          privateIPAllocationMethod: 'Dynamic'
          subnet: {
            id: subnetId
          }
        }
      }
    ]
  }
}

resource vm 'Microsoft.Compute/virtualMachines@2024-07-01' = {
  name: vmName
  location: location
  tags: tags
  identity: {
    type: 'SystemAssigned'
  }
  properties: {
    hardwareProfile: {
      vmSize: vmSize
    }
    storageProfile: {
      imageReference: {
        publisher: imagePublisher
        offer: imageOffer
        sku: imageSku
        version: imageVersion
      }
      osDisk: {
        name: osDiskName
        createOption: 'FromImage'
        diskSizeGB: osDiskSizeGb
        managedDisk: {
          storageAccountType: osDiskType
        }
        deleteOption: 'Delete'
      }
    }
    osProfile: {
      computerName: vmName
      adminUsername: adminUsername
      linuxConfiguration: {
        disablePasswordAuthentication: true
        ssh: {
          publicKeys: [
            {
              path: '/home/${adminUsername}/.ssh/authorized_keys'
              keyData: sshPublicKey
            }
          ]
        }
      }
    }
    networkProfile: {
      networkInterfaces: [
        {
          id: nic.id
          properties: {
            deleteOption: 'Delete'
          }
        }
      ]
    }
    diagnosticsProfile: {
      bootDiagnostics: {
        enabled: enableBootDiagnostics
      }
    }
  }
}

output vmId string = vm.id
output vmName string = vm.name
output nicId string = nic.id
output privateIpAddress string = nic.properties.ipConfigurations[0].properties.privateIPAddress
output principalId string = vm.identity.principalId
