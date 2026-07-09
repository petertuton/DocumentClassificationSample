targetScope = 'resourceGroup'

@description('Azure region for all resources.')
param location string = resourceGroup().location

@description('Short workload name used in resource naming.')
param workloadName string = 'docclass'

@description('Environment name suffix (for example: dev, test, prod).')
param environmentName string = 'dev'

@description('Tags applied to all resources.')
param tags object = {}

var compactBase = toLower(replace('${workloadName}${environmentName}${uniqueString(subscription().id, resourceGroup().id)}', '-', ''))
var storageAccountName = substring('st${compactBase}', 0, min(length('st${compactBase}'), 24))
var searchServiceName = substring('srch-${workloadName}-${environmentName}-${uniqueString(resourceGroup().id, 'search')}', 0, min(length('srch-${workloadName}-${environmentName}-${uniqueString(resourceGroup().id, 'search')}'), 60))
var serviceBusNamespaceName = substring('sbns-${workloadName}-${environmentName}-${uniqueString(resourceGroup().id, 'sb')}', 0, min(length('sbns-${workloadName}-${environmentName}-${uniqueString(resourceGroup().id, 'sb')}'), 50))
var cosmosAccountName = substring('cosmos-${workloadName}-${environmentName}-${uniqueString(resourceGroup().id, 'cosmos')}', 0, min(length('cosmos-${workloadName}-${environmentName}-${uniqueString(resourceGroup().id, 'cosmos')}'), 44))
var documentIntelligenceName = substring('form-${workloadName}-${environmentName}-${uniqueString(resourceGroup().id, 'docintel')}', 0, min(length('form-${workloadName}-${environmentName}-${uniqueString(resourceGroup().id, 'docintel')}'), 64))
var foundryAccountName = substring('ai-${workloadName}-${environmentName}-${uniqueString(resourceGroup().id, 'foundry')}', 0, min(length('ai-${workloadName}-${environmentName}-${uniqueString(resourceGroup().id, 'foundry')}'), 64))

var webPlanName = 'asp-${workloadName}-${environmentName}-web'
var webAppName = substring('app-${workloadName}-${environmentName}-${uniqueString(resourceGroup().id, 'web')}', 0, min(length('app-${workloadName}-${environmentName}-${uniqueString(resourceGroup().id, 'web')}'), 60))
var functionPlanName = 'asp-${workloadName}-${environmentName}-func'
var functionAppName = substring('func-${workloadName}-${environmentName}-${uniqueString(resourceGroup().id, 'func')}', 0, min(length('func-${workloadName}-${environmentName}-${uniqueString(resourceGroup().id, 'func')}'), 60))

module monitoring './modules/monitoring.bicep' = {
  name: 'monitoring-${environmentName}'
  params: {
    location: location
    workloadName: workloadName
    environmentName: environmentName
    tags: tags
  }
}

module data './modules/data.bicep' = {
  name: 'data-${environmentName}'
  params: {
    location: location
    storageAccountName: storageAccountName
    cosmosAccountName: cosmosAccountName
    tags: tags
  }
}

module messaging './modules/messaging.bicep' = {
  name: 'messaging-${environmentName}'
  params: {
    location: location
    serviceBusNamespaceName: serviceBusNamespaceName
    serviceBusQueueName: 'document-processing'
    tags: tags
  }
}

module ai './modules/ai.bicep' = {
  name: 'ai-${environmentName}'
  params: {
    location: location
    workloadName: workloadName
    environmentName: environmentName
    searchServiceName: searchServiceName
    documentIntelligenceName: documentIntelligenceName
    foundryAccountName: foundryAccountName
    foundryProjectName: '${workloadName}-${environmentName}-project'
    chatModelDeploymentName: 'gpt-5-mini'
    embeddingModelDeploymentName: 'text-embedding-3-large'
    searchServiceResourceId: '/subscriptions/${subscription().subscriptionId}/resourceGroups/${resourceGroup().name}/providers/Microsoft.Search/searchServices/${searchServiceName}'
    tags: tags
  }
}

module compute './modules/compute.bicep' = {
  name: 'compute-${environmentName}'
  params: {
    location: location
    webPlanName: webPlanName
    webAppName: webAppName
    functionPlanName: functionPlanName
    functionAppName: functionAppName
    storageAccountName: data.outputs.storageAccountName
    storageAccountId: data.outputs.storageAccountId
    cosmosAccountId: data.outputs.cosmosAccountId
    appInsightsConnectionString: monitoring.outputs.appInsightsConnectionString
    serviceBusNamespaceName: messaging.outputs.serviceBusNamespaceName
    serviceBusNamespaceId: messaging.outputs.serviceBusNamespaceId
    serviceBusQueueName: messaging.outputs.serviceBusQueueName
    searchServiceId: ai.outputs.searchServiceId
    documentIntelligenceId: ai.outputs.documentIntelligenceId
    foundryAccountId: ai.outputs.foundryAccountId
    cosmosEndpoint: data.outputs.cosmosEndpoint
    cosmosDatabaseName: data.outputs.cosmosDatabaseName
    cosmosContainerName: data.outputs.cosmosContainerName
    documentIntelligenceEndpoint: ai.outputs.documentIntelligenceEndpoint
    searchEndpoint: ai.outputs.searchEndpoint
    searchIndexName: 'document-chunks'
    foundryEndpoint: ai.outputs.foundryEndpoint
    foundryProjectName: ai.outputs.foundryProjectName
    agentId: ai.outputs.promptAgentApplicationName
    tags: tags
  }
}

output webAppName string = compute.outputs.webAppName
output functionAppName string = compute.outputs.functionAppName
output storageAccountName string = data.outputs.storageAccountName
output serviceBusNamespaceName string = messaging.outputs.serviceBusNamespaceName
output aiSearchServiceName string = ai.outputs.searchServiceName
output foundryAccountName string = ai.outputs.foundryAccountName
output promptAgentApplicationName string = ai.outputs.promptAgentApplicationName
