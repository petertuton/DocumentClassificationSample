@description('Azure region for all resources.')
param location string

@description('Short workload name used in resource naming.')
param workloadName string

@description('Environment name suffix (for example: dev, test, prod).')
param environmentName string

@description('Globally unique AI Search service name.')
param searchServiceName string

@description('Document Intelligence account name.')
param documentIntelligenceName string

@description('Foundry account name.')
param foundryAccountName string

@description('Foundry project name.')
param foundryProjectName string

@description('Chat model deployment name.')
param chatModelDeploymentName string = 'gpt-5-mini'

@description('Embedding model deployment name.')
param embeddingModelDeploymentName string = 'text-embedding-3-large'

@description('AI Search ARM resource ID to connect into Foundry project.')
param searchServiceResourceId string

@description('Tags applied to all resources.')
param tags object = {}

resource searchService 'Microsoft.Search/searchServices@2025-05-01' = {
  name: searchServiceName
  location: location
  sku: {
    name: 'standard'
  }
  tags: tags
  properties: {
    partitionCount: 1
    publicNetworkAccess: 'Enabled'
    replicaCount: 1
    semanticSearch: 'standard'
  }
}

resource documentIntelligence 'Microsoft.CognitiveServices/accounts@2025-06-01' = {
  name: documentIntelligenceName
  location: location
  kind: 'FormRecognizer'
  sku: {
    name: 'S0'
  }
  tags: tags
  properties: {
    customSubDomainName: documentIntelligenceName
    disableLocalAuth: false
    publicNetworkAccess: 'Enabled'
  }
}

resource foundryAccount 'Microsoft.CognitiveServices/accounts@2025-06-01' = {
  name: foundryAccountName
  location: location
  kind: 'AIServices'
  identity: {
    type: 'SystemAssigned'
  }
  sku: {
    name: 'S0'
  }
  tags: tags
  properties: {
    allowProjectManagement: true
    customSubDomainName: foundryAccountName
    disableLocalAuth: false
    dynamicThrottlingEnabled: false
    publicNetworkAccess: 'Enabled'
    restrictOutboundNetworkAccess: false
  }
}

resource foundryProject 'Microsoft.CognitiveServices/accounts/projects@2025-06-01' = {
  parent: foundryAccount
  name: foundryProjectName
  location: location
  properties: {
    description: 'Project for document classification chat and retrieval.'
    displayName: '${workloadName}-${environmentName}-project'
  }
}

resource chatModelDeployment 'Microsoft.CognitiveServices/accounts/deployments@2025-06-01' = {
  parent: foundryAccount
  name: chatModelDeploymentName
  sku: {
    name: 'GlobalStandard'
    capacity: 10
  }
  properties: {
    model: {
      format: 'OpenAI'
      name: 'gpt-5-mini'
      version: '2025-08-07'
    }
    raiPolicyName: 'Microsoft.DefaultV2'
  }
}

resource embeddingModelDeployment 'Microsoft.CognitiveServices/accounts/deployments@2025-06-01' = {
  parent: foundryAccount
  name: embeddingModelDeploymentName
  sku: {
    name: 'GlobalStandard'
    capacity: 10
  }
  properties: {
    model: {
      format: 'OpenAI'
      name: 'text-embedding-3-large'
      version: '1'
    }
    raiPolicyName: 'Microsoft.DefaultV2'
  }
}

resource projectSearchConnection 'Microsoft.CognitiveServices/accounts/projects/connections@2025-06-01' = {
  parent: foundryProject
  name: 'search-connection'
  properties: {
    authType: 'AAD'
    category: 'CognitiveSearch'
    target: searchServiceResourceId
  }
}

resource promptAgentApplication 'Microsoft.CognitiveServices/accounts/projects/applications@2025-12-01' = {
  parent: foundryProject
  name: 'prompt-agent-app'
  properties: {
    description: 'Prompt agent application for chat with indexed document data.'
    displayName: '${workloadName}-${environmentName}-prompt-agent'
    authorizationPolicy: {
      type: 'Default'
    }
    agents: []
  }
}

output searchServiceName string = searchService.name
output searchServiceId string = searchService.id
output searchEndpoint string = 'https://${searchService.name}.search.windows.net'
output documentIntelligenceId string = documentIntelligence.id
output documentIntelligenceEndpoint string = documentIntelligence.properties.endpoint
output foundryAccountName string = foundryAccount.name
output foundryAccountId string = foundryAccount.id
output foundryEndpoint string = foundryAccount.properties.endpoint
output foundryProjectName string = foundryProject.name
output promptAgentApplicationName string = promptAgentApplication.name
