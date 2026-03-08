using './main.bicep'

param location = 'eastus'
param namePrefix = 'docup'

param imageTag = 'latest'
param frontendImageName = 'document-uploader-frontend'
param apiImageName = 'document-uploader-api'

param documentContainerName = 'documents'

param auth0Domain = 'https://<your-tenant>.auth0.com'
param auth0Audience = 'https://your-api-identifier'
param auth0ClientId = '<your-auth0-client-id>'

param frontendCpu = 1
param frontendMemory = '2Gi'
param apiCpu = 1
param apiMemory = '2Gi'

param frontendTargetPort = 80
param apiTargetPort = 8080

param frontendMinReplicas = 1
param frontendMaxReplicas = 1
param apiMinReplicas = 1
param apiMaxReplicas = 1
