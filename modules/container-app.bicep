targetScope = 'resourceGroup'

param name string
param location string
param environmentResourceId string
param identityResourceId string
param registryServer string
param image string
param targetPort int
param cpu int
param memory string
param minReplicas int
param maxReplicas int
param environmentVariables array = []

resource app 'Microsoft.App/containerApps@2025-01-01' = {
  name: name
  location: location
  identity: {
    type: 'UserAssigned'
    userAssignedIdentities: {
      '${identityResourceId}': {}
    }
  }
  properties: {
    managedEnvironmentId: environmentResourceId
    configuration: {
      ingress: {
        external: true
        targetPort: targetPort
        transport: 'auto'
        allowInsecure: false
      }
      registries: [
        {
          server: registryServer
          identity: identityResourceId
        }
      ]
      activeRevisionsMode: 'Single'
    }
    template: {
      containers: [
        {
          name: 'main'
          image: image
          env: environmentVariables
          resources: {
            cpu: cpu
            memory: memory
          }
        }
      ]
      scale: {
        minReplicas: minReplicas
        maxReplicas: maxReplicas
      }
    }
  }
}

output name string = app.name
output resourceId string = app.id
output fqdn string = app.properties.configuration.ingress.fqdn
