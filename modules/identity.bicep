targetScope = 'resourceGroup'

param name string
param location string

resource userIdentity 'Microsoft.ManagedIdentity/userAssignedIdentities@2024-11-30' = {
  name: name
  location: location
}

output name string = userIdentity.name
output id string = userIdentity.id
output principalId string = userIdentity.properties.principalId
output clientId string = userIdentity.properties.clientId
