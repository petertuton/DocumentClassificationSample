# DocumentClassificationSample

`DocumentClassificationSample` is a .NET sample that implements an Azure-based document classification pipeline with a Web API front end, Durable Functions processing, and Azure AI services for extraction, indexing, and chat retrieval.

This sample is based on the Azure reference architecture **Automate document classification with Durable Functions**:  
https://learn.microsoft.com/en-us/azure/architecture/ai-ml/architecture/automate-document-classification-durable-functions

> **Disclaimer:** This project is for **demonstration and educational purposes only**.

## Architecture

The solution includes:

- **DocumentClassification.WebApp** (`src\DocumentClassification.WebApp`): ASP.NET Core API for upload (`/api/documents/upload`) and chat (`/api/chat`).
- **DocumentClassification.Functions** (`src\DocumentClassification.Functions`): Azure Functions (Durable + Service Bus trigger) for asynchronous processing.
- **Infrastructure as Code** (`infra\main.bicep` + modules): provisions compute, data, messaging, monitoring, and AI resources.

Core Azure resources provisioned by Bicep:

- App Service (Web App + App Service Plan)
- Function App (Consumption plan)
- Storage Account (blob storage)
- Service Bus (queue: `document-processing`)
- Cosmos DB (database: `metadata`, container: `documents`)
- Azure AI Search
- Azure AI Document Intelligence
- Azure AI Foundry account/project + model deployments
- Log Analytics + Application Insights

## Deploy infrastructure with Bicep

From the repository root, sign in and select the target subscription.

### Bash

```bash
az login
az account set --subscription "<subscription-id-or-name>"

RESOURCE_GROUP="rg-docclass-dev"
LOCATION="eastus2"
DEPLOYMENT_NAME="docclass-$(date +%Y%m%d%H%M%S)"

az group create --name "$RESOURCE_GROUP" --location "$LOCATION"

az deployment group create \
  --resource-group "$RESOURCE_GROUP" \
  --name "$DEPLOYMENT_NAME" \
  --template-file "infra/main.bicep" \
  --parameters "infra/main.bicepparam"
```

### PowerShell

```powershell
az login
az account set --subscription "<subscription-id-or-name>"

$resourceGroup = "rg-docclass-dev"
$location = "eastus2"
$deploymentName = "docclass-$(Get-Date -Format 'yyyyMMddHHmmss')"

az group create --name $resourceGroup --location $location

az deployment group create `
  --resource-group $resourceGroup `
  --name $deploymentName `
  --template-file "infra\main.bicep" `
  --parameters "infra\main.bicepparam"
```

To read output app names from the deployment:

### Bash

```bash
WEB_APP_NAME=$(az deployment group show -g "$RESOURCE_GROUP" -n "$DEPLOYMENT_NAME" --query "properties.outputs.webAppName.value" -o tsv)
FUNCTION_APP_NAME=$(az deployment group show -g "$RESOURCE_GROUP" -n "$DEPLOYMENT_NAME" --query "properties.outputs.functionAppName.value" -o tsv)
echo "$WEB_APP_NAME"
echo "$FUNCTION_APP_NAME"
```

### PowerShell

```powershell
$webAppName = az deployment group show -g $resourceGroup -n $deploymentName --query "properties.outputs.webAppName.value" -o tsv
$functionAppName = az deployment group show -g $resourceGroup -n $deploymentName --query "properties.outputs.functionAppName.value" -o tsv
$webAppName
$functionAppName
```

## Test locally

Prerequisites:

- .NET SDK 10
- Azure Functions Core Tools v4
- Azurite (for local `AzureWebJobsStorage`)
- Azure CLI authenticated to the subscription that hosts your shared resources

1) Update `src\DocumentClassification.Functions\local.settings.json` with real endpoints and names.  
2) Export the same environment variables for `src\DocumentClassification.WebApp` before running the web app.

### Bash

```bash
# Terminal 1: start Azurite
azurite --silent --location .azurite --debug .azurite/debug.log

# Terminal 2: run Functions
cd src/DocumentClassification.Functions
func start

# Terminal 3: run Web API (set required env vars first)
export SERVICEBUS_CONNECTION__fullyQualifiedNamespace="<namespace>.servicebus.windows.net"
export SERVICEBUS_QUEUE="document-processing"
export BLOB_SERVICE_ENDPOINT="https://<storage-account>.blob.core.windows.net"
export COSMOS_ENDPOINT="https://<cosmos-account>.documents.azure.com:443/"
export COSMOS_DATABASE_NAME="metadata"
export COSMOS_CONTAINER_NAME="documents"
export DOCUMENT_INTELLIGENCE_ENDPOINT="https://<docintel>.cognitiveservices.azure.com/"
export AI_SEARCH_ENDPOINT="https://<search>.search.windows.net"
export AI_SEARCH_INDEX_NAME="document-chunks"
export FOUNDRY_ENDPOINT="https://<foundry>.services.ai.azure.com/"
export FOUNDRY_PROJECT_NAME="<foundry-project-name>"
export AGENT_ID="<agent-id-or-app-name>"

cd src/DocumentClassification.WebApp
dotnet run --urls "http://localhost:8080"
```

### PowerShell

```powershell
# Terminal 1: start Azurite
azurite --silent --location .azurite --debug .azurite\debug.log

# Terminal 2: run Functions
Set-Location .\src\DocumentClassification.Functions
func start

# Terminal 3: run Web API (set required env vars first)
$env:SERVICEBUS_CONNECTION__fullyQualifiedNamespace = "<namespace>.servicebus.windows.net"
$env:SERVICEBUS_QUEUE = "document-processing"
$env:BLOB_SERVICE_ENDPOINT = "https://<storage-account>.blob.core.windows.net"
$env:COSMOS_ENDPOINT = "https://<cosmos-account>.documents.azure.com:443/"
$env:COSMOS_DATABASE_NAME = "metadata"
$env:COSMOS_CONTAINER_NAME = "documents"
$env:DOCUMENT_INTELLIGENCE_ENDPOINT = "https://<docintel>.cognitiveservices.azure.com/"
$env:AI_SEARCH_ENDPOINT = "https://<search>.search.windows.net"
$env:AI_SEARCH_INDEX_NAME = "document-chunks"
$env:FOUNDRY_ENDPOINT = "https://<foundry>.services.ai.azure.com/"
$env:FOUNDRY_PROJECT_NAME = "<foundry-project-name>"
$env:AGENT_ID = "<agent-id-or-app-name>"

Set-Location .\src\DocumentClassification.WebApp
dotnet run --urls "http://localhost:8080"
```

Run a local upload test:

### Bash

```bash
curl -X POST "http://localhost:8080/api/documents/upload" \
  -F "file=@./sample.pdf"
```

### PowerShell

```powershell
Invoke-RestMethod `
  -Uri "http://localhost:8080/api/documents/upload" `
  -Method Post `
  -Form @{ file = Get-Item ".\sample.pdf" }
```

## Test on Azure

If app code is not already deployed, publish both projects and deploy artifacts to the Bicep-created app names.

### Bash

```bash
mkdir -p out

dotnet publish "src/DocumentClassification.WebApp/DocumentClassification.WebApp.csproj" -c Release -o "./out/webapp"
dotnet publish "src/DocumentClassification.Functions/DocumentClassification.Functions.csproj" -c Release -o "./out/functionapp"

(cd out/webapp && zip -r ../webapp.zip .)
(cd out/functionapp && zip -r ../functionapp.zip .)

az webapp deploy --resource-group "$RESOURCE_GROUP" --name "$WEB_APP_NAME" --src-path "./out/webapp.zip" --type zip
az functionapp deployment source config-zip --resource-group "$RESOURCE_GROUP" --name "$FUNCTION_APP_NAME" --src "./out/functionapp.zip"
```

### PowerShell

```powershell
New-Item -ItemType Directory -Path .\out -Force | Out-Null

dotnet publish ".\src\DocumentClassification.WebApp\DocumentClassification.WebApp.csproj" -c Release -o ".\out\webapp"
dotnet publish ".\src\DocumentClassification.Functions\DocumentClassification.Functions.csproj" -c Release -o ".\out\functionapp"

Compress-Archive -Path ".\out\webapp\*" -DestinationPath ".\out\webapp.zip" -Force
Compress-Archive -Path ".\out\functionapp\*" -DestinationPath ".\out\functionapp.zip" -Force

az webapp deploy --resource-group $resourceGroup --name $webAppName --src-path ".\out\webapp.zip" --type zip
az functionapp deployment source config-zip --resource-group $resourceGroup --name $functionAppName --src ".\out\functionapp.zip"
```

Smoke test the deployed API:

### Bash

```bash
WEB_APP_URL="https://$(az webapp show -g "$RESOURCE_GROUP" -n "$WEB_APP_NAME" --query defaultHostName -o tsv)"

curl "$WEB_APP_URL/swagger/index.html"
curl -X POST "$WEB_APP_URL/api/documents/upload" -F "file=@./sample.pdf"
```

### PowerShell

```powershell
$webAppUrl = "https://$(az webapp show -g $resourceGroup -n $webAppName --query defaultHostName -o tsv)"

Invoke-WebRequest -Uri "$webAppUrl/swagger/index.html" -Method Get
Invoke-RestMethod -Uri "$webAppUrl/api/documents/upload" -Method Post -Form @{ file = Get-Item ".\sample.pdf" }
```

Check processing activity in Application Insights:

### Bash

```bash
APP_INSIGHTS_NAME="appi-docclass-dev"
az monitor app-insights query \
  --resource-group "$RESOURCE_GROUP" \
  --app "$APP_INSIGHTS_NAME" \
  --analytics-query "traces | where message has 'Orchestration started' | order by timestamp desc | take 20"
```

### PowerShell

```powershell
$appInsightsName = "appi-docclass-dev"
az monitor app-insights query `
  --resource-group $resourceGroup `
  --app $appInsightsName `
  --analytics-query "traces | where message has 'Orchestration started' | order by timestamp desc | take 20"
```
