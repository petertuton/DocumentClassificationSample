@description('Azure region for all resources.')
param location string

@description('App Service Plan name for the web app.')
param webPlanName string

@description('Web app name.')
param webAppName string

@description('App Service Plan name for Function App.')
param functionPlanName string

@description('Function App name.')
param functionAppName string

@description('Storage Account name used by Azure Functions.')
param storageAccountName string

@description('Application Insights connection string.')
param appInsightsConnectionString string

@description('Service Bus namespace name.')
param serviceBusNamespaceName string

@description('Service Bus queue name.')
param serviceBusQueueName string

@description('Cosmos DB endpoint URL.')
param cosmosEndpoint string

@description('Document Intelligence endpoint URL.')
param documentIntelligenceEndpoint string

@description('AI Search endpoint URL.')
param searchEndpoint string

@description('Foundry account endpoint URL.')
param foundryEndpoint string

@description('Foundry project name.')
param foundryProjectName string

@description('Foundry agent ID used by the chat API (set after agent creation).')
param agentId string = ''

@description('AI Search index name for document embeddings.')
param searchIndexName string

@description('Cosmos DB database name.')
param cosmosDatabaseName string

@description('Cosmos DB container name.')
param cosmosContainerName string

@description('Tags applied to all resources.')
param tags object = {}

var storageConnectionString = 'DefaultEndpointsProtocol=https;AccountName=${storageAccountName};AccountKey=${listKeys(resourceId('Microsoft.Storage/storageAccounts', storageAccountName), '2025-01-01').keys[0].value};EndpointSuffix=${environment().suffixes.storage}'
var blobServiceEndpoint = 'https://${storageAccountName}.blob.${environment().suffixes.storage}'
var serviceBusFqdn = '${serviceBusNamespaceName}.servicebus.windows.net'

resource webPlan 'Microsoft.Web/serverfarms@2024-11-01' = {
  name: webPlanName
  location: location
  kind: 'linux'
  sku: {
    name: 'B1'
    tier: 'Basic'
    size: 'B1'
    capacity: 1
  }
  tags: tags
  properties: {
    reserved: true
  }
}

resource webApp 'Microsoft.Web/sites@2024-11-01' = {
  name: webAppName
  location: location
  kind: 'app,linux'
  identity: {
    type: 'SystemAssigned'
  }
  tags: tags
  properties: {
    serverFarmId: webPlan.id
    httpsOnly: true
    siteConfig: {
      linuxFxVersion: 'DOTNETCORE|10.0'
      appSettings: [
        {
          name: 'APPLICATIONINSIGHTS_CONNECTION_STRING'
          value: appInsightsConnectionString
        }
        {
          name: 'SERVICEBUS_CONNECTION__fullyQualifiedNamespace'
          value: serviceBusFqdn
        }
        {
          name: 'SERVICEBUS_QUEUE'
          value: serviceBusQueueName
        }
        {
          name: 'BLOB_SERVICE_ENDPOINT'
          value: blobServiceEndpoint
        }
        {
          name: 'COSMOS_ENDPOINT'
          value: cosmosEndpoint
        }
        {
          name: 'COSMOS_DATABASE_NAME'
          value: cosmosDatabaseName
        }
        {
          name: 'COSMOS_CONTAINER_NAME'
          value: cosmosContainerName
        }
        {
          name: 'DOCUMENT_INTELLIGENCE_ENDPOINT'
          value: documentIntelligenceEndpoint
        }
        {
          name: 'AI_SEARCH_ENDPOINT'
          value: searchEndpoint
        }
        {
          name: 'AI_SEARCH_INDEX_NAME'
          value: searchIndexName
        }
        {
          name: 'FOUNDRY_ENDPOINT'
          value: foundryEndpoint
        }
        {
          name: 'FOUNDRY_PROJECT_NAME'
          value: foundryProjectName
        }
        {
          name: 'AGENT_ID'
          value: agentId
        }
      ]
    }
  }
}

resource functionPlan 'Microsoft.Web/serverfarms@2024-11-01' = {
  name: functionPlanName
  location: location
  kind: 'functionapp'
  sku: {
    name: 'Y1'
    tier: 'Dynamic'
  }
  tags: tags
}

resource functionApp 'Microsoft.Web/sites@2024-11-01' = {
  name: functionAppName
  location: location
  kind: 'functionapp'
  identity: {
    type: 'SystemAssigned'
  }
  tags: tags
  properties: {
    serverFarmId: functionPlan.id
    httpsOnly: true
    siteConfig: {
      appSettings: [
        {
          name: 'AzureWebJobsStorage'
          value: storageConnectionString
        }
        {
          name: 'FUNCTIONS_EXTENSION_VERSION'
          value: '~4'
        }
        {
          name: 'FUNCTIONS_WORKER_RUNTIME'
          value: 'dotnet-isolated'
        }
        {
          name: 'APPLICATIONINSIGHTS_CONNECTION_STRING'
          value: appInsightsConnectionString
        }
        {
          name: 'SERVICEBUS_CONNECTION__fullyQualifiedNamespace'
          value: serviceBusFqdn
        }
        {
          name: 'SERVICEBUS_QUEUE'
          value: serviceBusQueueName
        }
        {
          name: 'BLOB_SERVICE_ENDPOINT'
          value: blobServiceEndpoint
        }
        {
          name: 'COSMOS_ENDPOINT'
          value: cosmosEndpoint
        }
        {
          name: 'COSMOS_DATABASE_NAME'
          value: cosmosDatabaseName
        }
        {
          name: 'COSMOS_CONTAINER_NAME'
          value: cosmosContainerName
        }
        {
          name: 'DOCUMENT_INTELLIGENCE_ENDPOINT'
          value: documentIntelligenceEndpoint
        }
        {
          name: 'AI_SEARCH_ENDPOINT'
          value: searchEndpoint
        }
        {
          name: 'AI_SEARCH_INDEX_NAME'
          value: searchIndexName
        }
        {
          name: 'FOUNDRY_ENDPOINT'
          value: foundryEndpoint
        }
        {
          name: 'FOUNDRY_PROJECT_NAME'
          value: foundryProjectName
        }
        {
          name: 'AGENT_ID'
          value: agentId
        }
      ]
    }
  }
}

output webAppName string = webApp.name
output functionAppName string = functionApp.name
