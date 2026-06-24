targetScope = 'subscription'

@description('Deployment posture/environment name used for tags and naming.')
param environmentName string = 'demo-sandbox'

@description('Target resource group name.')
param resourceGroupName string = 'databricks_retail_poc'

@description('Primary Azure region for this scaffold.')
@allowed([
  'swedencentral'
])
param location string = 'swedencentral'

@description('Existing or to-be-created Foundry account name.')
param aiFoundryResourceName string = 'ibmarketpricingfdry'

@description('Foundry project name.')
param aiFoundryProjectName string = 'ib-market-pricing'

@description('Deployer principal object id for project RBAC.')
param principalId string

@description('Deployer principal type for project RBAC.')
param principalType string

@description('Model deployments forwarded by azd ai agent.')
param aiProjectDeploymentsJson string = '[]'

@description('Enable monitoring resources in the Foundry scaffold.')
param enableMonitoring bool = true

@description('Enable hosted agents and ACR provisioning.')
param enableHostedAgents bool = true

@description('Refreshed hosted-agent preview requires capability host disabled.')
param enableCapabilityHost bool = false

@description('Azure APIM base URL used by the Databricks Genie MCP facade.')
param apimBaseUrl string = ''

@description('Azure APIM service name for the demo gateway.')
param apimServiceName string = 'ibmarketpricingapim'

@description('APIM publisher display name.')
param apimPublisherName string = 'Wes Boyd'

@description('APIM publisher email.')
param apimPublisherEmail string = 'wes.boyd@capgemini.com'

@description('AAD scope requested for the APIM facade.')
param apimScope string = 'api://apim/.default'

@description('Databricks workspace URL for operator traceability.')
param databricksWorkspaceUrl string = 'https://adb-7405611312662438.18.azuredatabricks.net/?o=7405611312662438'

@description('Databricks Genie space backing the demo.')
param databricksGenieSpaceName string = 'Market Product Pricing Analysis'

var tags = {
  'azd-env-name': environmentName
  'threadlight-deployment-target': 'demo-sandbox'
  'threadlight-process': 'imperial-brands-market-pricing-assistant'
}

resource rg 'Microsoft.Resources/resourceGroups@2021-04-01' = {
  name: resourceGroupName
  location: location
  tags: tags
}

module rgResources 'rg-resources.bicep' = {
  scope: rg
  name: 'threadlight-rg-resources'
  params: {
    environmentName: environmentName
    location: location
    aiFoundryResourceName: aiFoundryResourceName
    aiFoundryProjectName: aiFoundryProjectName
    principalId: principalId
    principalType: principalType
    aiProjectDeploymentsJson: aiProjectDeploymentsJson
    enableMonitoring: enableMonitoring
    enableHostedAgents: enableHostedAgents
    enableCapabilityHost: enableCapabilityHost
    apimBaseUrl: apimBaseUrl
    apimServiceName: apimServiceName
    apimPublisherName: apimPublisherName
    apimPublisherEmail: apimPublisherEmail
    apimScope: apimScope
    databricksWorkspaceUrl: databricksWorkspaceUrl
    databricksGenieSpaceName: databricksGenieSpaceName
  }
}

output AZURE_RESOURCE_GROUP string = resourceGroupName
output AZURE_AI_ACCOUNT_ID string = rgResources.outputs.AZURE_AI_ACCOUNT_ID
output AZURE_AI_PROJECT_ID string = rgResources.outputs.AZURE_AI_PROJECT_ID
output AZURE_AI_FOUNDRY_PROJECT_ID string = rgResources.outputs.AZURE_AI_FOUNDRY_PROJECT_ID
output AZURE_AI_ACCOUNT_NAME string = rgResources.outputs.AZURE_AI_ACCOUNT_NAME
output AZURE_AI_PROJECT_NAME string = rgResources.outputs.AZURE_AI_PROJECT_NAME
output AZURE_AI_PROJECT_ENDPOINT string = rgResources.outputs.AZURE_AI_PROJECT_ENDPOINT
output FOUNDRY_PROJECT_ENDPOINT string = rgResources.outputs.FOUNDRY_PROJECT_ENDPOINT
output AZURE_OPENAI_ENDPOINT string = rgResources.outputs.AZURE_OPENAI_ENDPOINT
output APPLICATIONINSIGHTS_CONNECTION_STRING string = rgResources.outputs.APPLICATIONINSIGHTS_CONNECTION_STRING
output APPLICATIONINSIGHTS_RESOURCE_ID string = rgResources.outputs.APPLICATIONINSIGHTS_RESOURCE_ID
output AZURE_AI_PROJECT_ACR_CONNECTION_NAME string = rgResources.outputs.AZURE_AI_PROJECT_ACR_CONNECTION_NAME
output AZURE_CONTAINER_REGISTRY_ENDPOINT string = rgResources.outputs.AZURE_CONTAINER_REGISTRY_ENDPOINT
output AZURE_AI_SEARCH_CONNECTION_NAME string = rgResources.outputs.AZURE_AI_SEARCH_CONNECTION_NAME
output AZURE_AI_SEARCH_SERVICE_NAME string = rgResources.outputs.AZURE_AI_SEARCH_SERVICE_NAME
output POLICY_LOOKUP_SEARCH_CONNECTION_NAME string = rgResources.outputs.POLICY_LOOKUP_SEARCH_CONNECTION_NAME
output POLICY_LOOKUP_SEARCH_SERVICE_NAME string = rgResources.outputs.POLICY_LOOKUP_SEARCH_SERVICE_NAME
output APIM_BASE_URL string = rgResources.outputs.APIM_BASE_URL
output APIM_SERVICE_NAME string = rgResources.outputs.APIM_SERVICE_NAME
output GENIE_PRICING_MCP_URL string = rgResources.outputs.GENIE_PRICING_MCP_URL
output WORKSPACE_URL string = rgResources.outputs.WORKSPACE_URL
output SHARED_UAMI_CLIENT_ID string = rgResources.outputs.SHARED_UAMI_CLIENT_ID
output SHARED_UAMI_RESOURCE_ID string = rgResources.outputs.SHARED_UAMI_RESOURCE_ID
output CONTAINER_APPS_ENVIRONMENT_NAME string = rgResources.outputs.CONTAINER_APPS_ENVIRONMENT_NAME
