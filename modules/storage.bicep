targetScope = 'resourceGroup'

param name string
param location string
param documentContainerName string

resource storage 'Microsoft.Storage/storageAccounts@2024-01-01' = {
  name: name
  location: location
  sku: {
    name: 'Standard_LRS'
  }
  kind: 'StorageV2'
  properties: {
    accessTier: 'Hot'
    minimumTlsVersion: 'TLS1_2'
    allowBlobPublicAccess: false
    allowSharedKeyAccess: true
    supportsHttpsTrafficOnly: true
  }
}

resource blobService 'Microsoft.Storage/storageAccounts/blobServices@2024-01-01' = {
  name: 'default'
  parent: storage
  properties: {
    changeFeed: {
      enabled: true
    }
    containerDeleteRetentionPolicy: {
      enabled: true
      days: 7
    }
    deleteRetentionPolicy: {
      enabled: true
      days: 7
    }
  }
}

resource documentsContainer 'Microsoft.Storage/storageAccounts/blobServices/containers@2024-01-01' = {
  name: documentContainerName
  parent: blobService
  properties: {
    publicAccess: 'None'
  }
}

output storageAccountName string = storage.name
output storageResourceId string = storage.id
output blobEndpoint string = storage.properties.primaryEndpoints.blob
output documentContainerNameOutput string = documentsContainer.name
output documentContainerResourceId string = documentsContainer.id
