targetScope = 'resourceGroup'

param name string
param location string

resource logAnalytics 'Microsoft.OperationalInsights/workspaces@2025-02-01' = {
  name: name
  location: location
  properties: {
    sku: {
      name: 'PerGB2018'
    }
    retentionInDays: 30
    features: {
      disableLocalAuth: false
      enableLogAccessUsingOnlyResourcePermissions: true
    }
    publicNetworkAccessForIngestion: 'Enabled'
    publicNetworkAccessForQuery: 'Enabled'
  }
}

output name string = logAnalytics.name
output id string = logAnalytics.id
output customerId string = logAnalytics.properties.customerId
@secure()
output sharedKey string = logAnalytics.listKeys().primarySharedKey
