using './main.bicep'

param location = 'eastus2'
param workloadName = 'docclass'
param environmentName = 'dev'
param tags = {
  workload: 'document-classification'
  architecture: 'durable-functions-reference'
  environment: 'dev'
}
