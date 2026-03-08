targetScope = 'resourceGroup'

@description('Azure region for all resources.')
param location string = resourceGroup().location

@description('Short prefix used in resource names.')
@maxLength(12)
param namePrefix string = 'docup'

@description('Container image tag to deploy for both frontend and API images.')
param imageTag string = 'latest'

@description('Frontend image repository name in ACR.')
param frontendImageName string = 'document-uploader-frontend'

@description('API image repository name in ACR.')
param apiImageName string = 'document-uploader-api'

@description('Document blob container name.')
param documentContainerName string = 'documents'

@description('Auth0 domain URL used by both frontend and API, for example: https://tenant.auth0.com')
param auth0Domain string

@description('Auth0 audience (API identifier) used by both frontend and API.')
param auth0Audience string

@description('Auth0 client ID used by frontend app.')
param auth0ClientId string

@description('Frontend app CPU in vCores.')
param frontendCpu int = 1

@description('Frontend app memory in Gi (for example: 2Gi).')
param frontendMemory string = '2Gi'

@description('API app CPU in vCores.')
param apiCpu int = 1

@description('API app memory in Gi (for example: 2Gi).')
param apiMemory string = '2Gi'

@description('Frontend ingress target port in container.')
param frontendTargetPort int = 80

@description('API ingress target port in container.')
param apiTargetPort int = 8080

@description('Minimum replicas for frontend app.')
param frontendMinReplicas int = 1

@description('Maximum replicas for frontend app.')
param frontendMaxReplicas int = 3

@description('Minimum replicas for API app.')
param apiMinReplicas int = 1

@description('Maximum replicas for API app.')
param apiMaxReplicas int = 3

var suffix = toLower(uniqueString(subscription().subscriptionId, resourceGroup().id))
var normalizedPrefix = toLower(replace(namePrefix, '-', ''))

var logAnalyticsWorkspaceName = take('${normalizedPrefix}law${suffix}', 63)
var containerAppsEnvName = take('${normalizedPrefix}cae${suffix}', 32)
var acrName = take('${normalizedPrefix}acr${suffix}', 50)
var storageAccountName = take('${normalizedPrefix}st${suffix}', 24)
var frontendIdentityName = take('${normalizedPrefix}idfe${suffix}', 128)
var apiIdentityName = take('${normalizedPrefix}idapi${suffix}', 128)
var frontendContainerAppName = take('${normalizedPrefix}fe${suffix}', 32)
var apiContainerAppName = take('${normalizedPrefix}api${suffix}', 32)

module logAnalyticsModule './modules/log-analytics.bicep' = {
  name: 'logAnalytics'
  params: {
    name: logAnalyticsWorkspaceName
    location: location
  }
}

module containerAppsEnvironmentModule './modules/container-app-environment.bicep' = {
  name: 'containerAppsEnvironment'
  params: {
    name: containerAppsEnvName
    location: location
    logAnalyticsCustomerId: logAnalyticsModule.outputs.customerId
    logAnalyticsSharedKey: logAnalyticsModule.outputs.sharedKey
  }
}

module acrModule './modules/acr.bicep' = {
  name: 'acr'
  params: {
    name: acrName
    location: location
  }
}

module storageModule './modules/storage.bicep' = {
  name: 'storage'
  params: {
    name: storageAccountName
    location: location
    documentContainerName: documentContainerName
  }
}

module frontendIdentityModule './modules/identity.bicep' = {
  name: 'frontendIdentity'
  params: {
    name: frontendIdentityName
    location: location
  }
}

module apiIdentityModule './modules/identity.bicep' = {
  name: 'apiIdentity'
  params: {
    name: apiIdentityName
    location: location
  }
}

module frontendAcrPullRole './modules/rbac-acr-pull.bicep' = {
  name: 'frontendAcrPullRole'
  params: {
    acrName: acrModule.outputs.name
    principalId: frontendIdentityModule.outputs.principalId
  }
}

module apiAcrPullRole './modules/rbac-acr-pull.bicep' = {
  name: 'apiAcrPullRole'
  params: {
    acrName: acrModule.outputs.name
    principalId: apiIdentityModule.outputs.principalId
  }
}

module apiBlobRole './modules/rbac-blob-contributor.bicep' = {
  name: 'apiBlobRole'
  params: {
    storageAccountName: storageModule.outputs.storageAccountName
    containerName: storageModule.outputs.documentContainerNameOutput
    principalId: apiIdentityModule.outputs.principalId
  }
}

var frontendImage = '${acrModule.outputs.loginServer}/${frontendImageName}:${imageTag}'
var apiImage = '${acrModule.outputs.loginServer}/${apiImageName}:${imageTag}'

module apiAppModule './modules/container-app.bicep' = {
  name: 'apiApp'
  params: {
    name: apiContainerAppName
    location: location
    environmentResourceId: containerAppsEnvironmentModule.outputs.id
    identityResourceId: apiIdentityModule.outputs.id
    registryServer: acrModule.outputs.loginServer
    image: apiImage
    targetPort: apiTargetPort
    cpu: apiCpu
    memory: apiMemory
    minReplicas: apiMinReplicas
    maxReplicas: apiMaxReplicas
    environmentVariables: [
      {
        name: 'Auth0__Domain'
        value: auth0Domain
      }
      {
        name: 'Auth0__Audience'
        value: auth0Audience
      }
      {
        name: 'AzureBlob__UseEmulator'
        value: 'false'
      }
      {
        name: 'AzureBlob__StorageAccountUri'
        value: storageModule.outputs.blobEndpoint
      }
      {
        name: 'AzureBlob__ContainerName'
        value: documentContainerName
      }
      {
        name: 'AZURE_CLIENT_ID'
        value: apiIdentityModule.outputs.clientId
      }
    ]
  }
  dependsOn: [
    apiAcrPullRole
    apiBlobRole
  ]
}

module frontendAppModule './modules/container-app.bicep' = {
  name: 'frontendApp'
  params: {
    name: frontendContainerAppName
    location: location
    environmentResourceId: containerAppsEnvironmentModule.outputs.id
    identityResourceId: frontendIdentityModule.outputs.id
    registryServer: acrModule.outputs.loginServer
    image: frontendImage
    targetPort: frontendTargetPort
    cpu: frontendCpu
    memory: frontendMemory
    minReplicas: frontendMinReplicas
    maxReplicas: frontendMaxReplicas
    environmentVariables: [
      {
        name: 'VITE_API_BASE_URL'
        value: 'https://${apiAppModule.outputs.fqdn}'
      }
      {
        name: 'VITE_AUTH0_DOMAIN'
        value: auth0Domain
      }
      {
        name: 'VITE_AUTH0_CLIENT_ID'
        value: auth0ClientId
      }
      {
        name: 'VITE_AUTH0_AUDIENCE'
        value: auth0Audience
      }
    ]
  }
  dependsOn: [
    frontendAcrPullRole
  ]
}

output acrName string = acrModule.outputs.name
output acrLoginServer string = acrModule.outputs.loginServer
output storageAccountName string = storageModule.outputs.storageAccountName
output storageAccountBlobEndpoint string = storageModule.outputs.blobEndpoint
output documentContainerNameOutput string = storageModule.outputs.documentContainerNameOutput
output containerAppsEnvironmentName string = containerAppsEnvironmentModule.outputs.name
output frontendContainerAppNameOutput string = frontendAppModule.outputs.name
output backendContainerAppNameOutput string = apiAppModule.outputs.name
output frontendUrl string = 'https://${frontendAppModule.outputs.fqdn}'
output apiUrl string = 'https://${apiAppModule.outputs.fqdn}'
output frontendIdentityClientId string = frontendIdentityModule.outputs.clientId
output apiIdentityClientId string = apiIdentityModule.outputs.clientId
