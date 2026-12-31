@description('Name of the Azure Compute Gallery (Image Gallery).')
param galleryName string

@description('Azure region for deployment.')
param location string = resourceGroup().location

@description('Description of the gallery.')
param galleryDescription string = 'Custom agent images for Managed DevOps Pools'

@description('Name of the base image definition.')
param imageDefinitionName string = 'ubuntu-2204-mdp-agent'

@description('Publisher name for the image definition.')
param imagePublisher string = 'NPCE'

@description('Offer name for the image definition.')
param imageOffer string = 'MDP-Agent'

@description('SKU name for the image definition.')
param imageSku string = 'ubuntu-2204'

@description('Tags to apply to resources.')
param tags object = {}

resource imageGallery 'Microsoft.Compute/galleries@2023-07-03' = {
  name: galleryName
  location: location
  tags: tags
  properties: {
    description: galleryDescription
  }
}

resource imageDefinition 'Microsoft.Compute/galleries/images@2023-07-03' = {
  parent: imageGallery
  name: imageDefinitionName
  location: location
  tags: tags
  properties: {
    osType: 'Linux'
    osState: 'Generalized'
    hyperVGeneration: 'V2'
    identifier: {
      publisher: imagePublisher
      offer: imageOffer
      sku: imageSku
    }
    recommended: {
      vCPUs: {
        min: 2
        max: 8
      }
      memory: {
        min: 4
        max: 32
      }
    }
  }
}

output galleryId string = imageGallery.id
output galleryName string = imageGallery.name
output imageDefinitionId string = imageDefinition.id
