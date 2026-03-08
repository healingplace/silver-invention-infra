# Infrastructure (Bicep)

This folder provisions Azure infrastructure for:
- Frontend app (Container Apps)
- .NET API app (Container Apps)
- Container image registry (ACR)
- Blob storage container for uploaded documents
- RBAC so API can read/write blob container using managed identity

## What this template deploys

1. `Microsoft.ContainerRegistry/registries` (ACR)
2. `Microsoft.Storage/storageAccounts` + blob container
3. `Microsoft.OperationalInsights/workspaces` (required for Container Apps environment logs)
4. `Microsoft.App/managedEnvironments` (Container Apps environment)
5. Two `Microsoft.ManagedIdentity/userAssignedIdentities` (frontend and API)
6. Two `Microsoft.App/containerApps` (frontend and API)
7. Role assignments:
   - `AcrPull` for both app identities at ACR scope
   - `Storage Blob Data Contributor` for API identity at blob container scope

## Why additional resources are required

- **Log Analytics Workspace** is required by Container Apps environment log configuration.
- **Container Apps Environment** is required to host Container Apps.
- **Managed Identities** are required for secure ACR pull and blob access without keys.

## Optional resources you may add later

- **Key Vault** to store app secrets and reference them from Container Apps.
- **Application Insights** for APM tracing if you want richer app telemetry.
- **Custom domain + certificates** for frontend/API ingress.
- **WAF / Front Door / API Management** for advanced edge protection and routing.

## Deploy

```bash
az deployment group create \
  --resource-group <resource-group-name> \
  --template-file infra/main.bicep \
  --parameters infra/main.bicepparam
```

## Post-deploy

1. Build and push both images to ACR repositories configured in `main.bicepparam`.
2. Ensure container ports match:
   - frontend image listens on `frontendTargetPort` (default `80`)
   - API image listens on `apiTargetPort` (default `8080`)
3. Validate Auth0 values in `main.bicepparam`.
