using './main.bicep'

param location = 'eastus'
param workloadName = 'docclass'
param environmentName = 'dev2'
param tags = {
  workload: 'document-classification'
  architecture: 'durable-functions-reference'
  environment: 'dev2'
}
