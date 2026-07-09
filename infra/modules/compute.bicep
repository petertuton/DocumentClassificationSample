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

@description('Storage Account resource ID.')
param storageAccountId string

@description('Application Insights connection string.')
param appInsightsConnectionString string

@description('Service Bus namespace name.')
param serviceBusNamespaceName string

@description('Service Bus namespace resource ID.')
param serviceBusNamespaceId string

@description('Service Bus queue name.')
param serviceBusQueueName string

@description('Cosmos DB endpoint URL.')
param cosmosEndpoint string

@description('Cosmos DB account resource ID.')
param cosmosAccountId string

@description('Document Intelligence endpoint URL.')
param documentIntelligenceEndpoint string

@description('AI Search endpoint URL.')
param searchEndpoint string

@description('AI Search service resource ID.')
param searchServiceId string

@description('Foundry account endpoint URL.')
param foundryEndpoint string

@description('Foundry account resource ID.')
param foundryAccountId string

@description('Document Intelligence account resource ID.')
param documentIntelligenceId string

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
var storageBlobDataContributorRoleId = subscriptionResourceId('Microsoft.Authorization/roleDefinitions', 'ba92f5b4-2d11-453d-a403-e96b0029c9fe')
var serviceBusDataSenderRoleId = subscriptionResourceId('Microsoft.Authorization/roleDefinitions', '69a216fc-b8fb-44d8-bc22-1f3c2cd27a39')
var serviceBusDataReceiverRoleId = subscriptionResourceId('Microsoft.Authorization/roleDefinitions', '4f6d3b9b-027b-4f4c-9142-0e5a2a2247e0')
var searchServiceContributorRoleId = subscriptionResourceId('Microsoft.Authorization/roleDefinitions', '7ca78c08-252a-4471-8644-bb5ff32d4ba0')
var searchIndexDataContributorRoleId = subscriptionResourceId('Microsoft.Authorization/roleDefinitions', '8ebe5a00-799e-43f5-93ac-243d3dce84a7')
var searchIndexDataReaderRoleId = subscriptionResourceId('Microsoft.Authorization/roleDefinitions', '1407120a-92aa-4202-b7e9-c0e197c71c8f')
var cognitiveServicesUserRoleId = subscriptionResourceId('Microsoft.Authorization/roleDefinitions', 'a97b65f3-24c7-4388-baec-2e87135dc908')
var cognitiveServicesOpenAiUserRoleId = subscriptionResourceId('Microsoft.Authorization/roleDefinitions', '5e0bd9bd-7b93-4f28-af87-19fc36ad61bd')
var cosmosSqlDataContributorRoleDefinitionId = '${cosmosAccountId}/sqlRoleDefinitions/00000000-0000-0000-0000-000000000002'
var storageAccountResourceName = last(split(storageAccountId, '/'))
var serviceBusNamespaceResourceName = last(split(serviceBusNamespaceId, '/'))
var cosmosAccountResourceName = last(split(cosmosAccountId, '/'))
var searchServiceResourceName = last(split(searchServiceId, '/'))
var foundryAccountResourceName = last(split(foundryAccountId, '/'))
var documentIntelligenceResourceName = last(split(documentIntelligenceId, '/'))

resource storageAccount 'Microsoft.Storage/storageAccounts@2025-01-01' existing = {
  name: storageAccountResourceName
}

resource serviceBusNamespace 'Microsoft.ServiceBus/namespaces@2024-01-01' existing = {
  name: serviceBusNamespaceResourceName
}

resource cosmosAccount 'Microsoft.DocumentDB/databaseAccounts@2025-04-15' existing = {
  name: cosmosAccountResourceName
}

resource searchService 'Microsoft.Search/searchServices@2025-05-01' existing = {
  name: searchServiceResourceName
}

resource foundryAccount 'Microsoft.CognitiveServices/accounts@2025-06-01' existing = {
  name: foundryAccountResourceName
}

resource documentIntelligenceAccount 'Microsoft.CognitiveServices/accounts@2025-06-01' existing = {
  name: documentIntelligenceResourceName
}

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

resource webBlobRoleAssignment 'Microsoft.Authorization/roleAssignments@2022-04-01' = {
  name: guid(storageAccount.id, webApp.name, storageBlobDataContributorRoleId)
  scope: storageAccount
  properties: {
    roleDefinitionId: storageBlobDataContributorRoleId
    principalId: webApp.identity.principalId
    principalType: 'ServicePrincipal'
  }
}

resource functionBlobRoleAssignment 'Microsoft.Authorization/roleAssignments@2022-04-01' = {
  name: guid(storageAccount.id, functionApp.name, storageBlobDataContributorRoleId)
  scope: storageAccount
  properties: {
    roleDefinitionId: storageBlobDataContributorRoleId
    principalId: functionApp.identity.principalId
    principalType: 'ServicePrincipal'
  }
}

resource webServiceBusSenderRoleAssignment 'Microsoft.Authorization/roleAssignments@2022-04-01' = {
  name: guid(serviceBusNamespace.id, webApp.name, serviceBusDataSenderRoleId)
  scope: serviceBusNamespace
  properties: {
    roleDefinitionId: serviceBusDataSenderRoleId
    principalId: webApp.identity.principalId
    principalType: 'ServicePrincipal'
  }
}

resource functionServiceBusReceiverRoleAssignment 'Microsoft.Authorization/roleAssignments@2022-04-01' = {
  name: guid(serviceBusNamespace.id, functionApp.name, serviceBusDataReceiverRoleId)
  scope: serviceBusNamespace
  properties: {
    roleDefinitionId: serviceBusDataReceiverRoleId
    principalId: functionApp.identity.principalId
    principalType: 'ServicePrincipal'
  }
}

resource webSearchReaderRoleAssignment 'Microsoft.Authorization/roleAssignments@2022-04-01' = {
  name: guid(searchService.id, webApp.name, searchIndexDataReaderRoleId)
  scope: searchService
  properties: {
    roleDefinitionId: searchIndexDataReaderRoleId
    principalId: webApp.identity.principalId
    principalType: 'ServicePrincipal'
  }
}

resource functionSearchServiceContributorRoleAssignment 'Microsoft.Authorization/roleAssignments@2022-04-01' = {
  name: guid(searchService.id, functionApp.name, searchServiceContributorRoleId)
  scope: searchService
  properties: {
    roleDefinitionId: searchServiceContributorRoleId
    principalId: functionApp.identity.principalId
    principalType: 'ServicePrincipal'
  }
}

resource functionSearchIndexContributorRoleAssignment 'Microsoft.Authorization/roleAssignments@2022-04-01' = {
  name: guid(searchService.id, functionApp.name, searchIndexDataContributorRoleId)
  scope: searchService
  properties: {
    roleDefinitionId: searchIndexDataContributorRoleId
    principalId: functionApp.identity.principalId
    principalType: 'ServicePrincipal'
  }
}

resource webFoundryOpenAiRoleAssignment 'Microsoft.Authorization/roleAssignments@2022-04-01' = {
  name: guid(foundryAccount.id, webApp.name, cognitiveServicesOpenAiUserRoleId)
  scope: foundryAccount
  properties: {
    roleDefinitionId: cognitiveServicesOpenAiUserRoleId
    principalId: webApp.identity.principalId
    principalType: 'ServicePrincipal'
  }
}

resource functionFoundryOpenAiRoleAssignment 'Microsoft.Authorization/roleAssignments@2022-04-01' = {
  name: guid(foundryAccount.id, functionApp.name, cognitiveServicesOpenAiUserRoleId)
  scope: foundryAccount
  properties: {
    roleDefinitionId: cognitiveServicesOpenAiUserRoleId
    principalId: functionApp.identity.principalId
    principalType: 'ServicePrincipal'
  }
}

resource functionDocIntelUserRoleAssignment 'Microsoft.Authorization/roleAssignments@2022-04-01' = {
  name: guid(documentIntelligenceAccount.id, functionApp.name, cognitiveServicesUserRoleId)
  scope: documentIntelligenceAccount
  properties: {
    roleDefinitionId: cognitiveServicesUserRoleId
    principalId: functionApp.identity.principalId
    principalType: 'ServicePrincipal'
  }
}

resource webCosmosSqlRoleAssignment 'Microsoft.DocumentDB/databaseAccounts/sqlRoleAssignments@2025-04-15' = {
  name: guid(cosmosAccount.id, webApp.name, 'cosmos-sql-data-contributor')
  parent: cosmosAccount
  properties: {
    principalId: webApp.identity.principalId
    roleDefinitionId: cosmosSqlDataContributorRoleDefinitionId
    scope: cosmosAccount.id
  }
}

resource functionCosmosSqlRoleAssignment 'Microsoft.DocumentDB/databaseAccounts/sqlRoleAssignments@2025-04-15' = {
  name: guid(cosmosAccount.id, functionApp.name, 'cosmos-sql-data-contributor')
  parent: cosmosAccount
  properties: {
    principalId: functionApp.identity.principalId
    roleDefinitionId: cosmosSqlDataContributorRoleDefinitionId
    scope: cosmosAccount.id
  }
}

output webAppName string = webApp.name
output functionAppName string = functionApp.name
