targetScope = 'resourceGroup'

@description('Deployment posture/environment name used for tags and naming.')
param environmentName string = 'demo-sandbox'

@description('Primary Azure region for this scaffold.')
param location string = resourceGroup().location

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

var aiProjectDeployments = json(aiProjectDeploymentsJson)
var tags = {
  'azd-env-name': environmentName
  'threadlight-deployment-target': 'demo-sandbox'
  'threadlight-process': 'imperial-brands-market-pricing-assistant'
}
var resourceToken = uniqueString(subscription().id, resourceGroup().id, location)
var acrName = 'cr${resourceToken}'
var sharedUamiName = 'uami-${resourceToken}'
var managedEnvironmentName = 'cae-${resourceToken}'
var mcpAppName = 'ca-genie-pricing-mcp-${substring(resourceToken, 0, 6)}'
var workspaceAppName = 'ca-workspace-${substring(resourceToken, 0, 6)}'
var placeholderImage = 'mcr.microsoft.com/azuredocs/containerapps-helloworld:latest'
var effectiveApimBaseUrl = empty(apimBaseUrl) ? 'https://${apimServiceName}.azure-api.net' : apimBaseUrl

module aiProject 'core/ai/ai-project.bicep' = {
  name: 'ai-project'
  params: {
    tags: tags
    location: location
    aiFoundryProjectName: aiFoundryProjectName
    principalId: principalId
    principalType: principalType
    existingAiAccountName: aiFoundryResourceName
    deployments: aiProjectDeployments
    connections: []
    connectionCredentials: {}
    additionalDependentResources: [
      {
        resource: 'registry'
        connectionName: 'agent-images'
      }
      {
        resource: 'storage'
        connectionName: 'knowledge-storage'
      }
      {
        resource: 'azure_ai_search'
        connectionName: 'policy-lookup'
      }
    ]
    enableMonitoring: enableMonitoring
    enableHostedAgents: enableHostedAgents
    enableCapabilityHost: enableCapabilityHost
  }
}

resource apim 'Microsoft.ApiManagement/service@2023-09-01-preview' = {
  name: apimServiceName
  location: location
  tags: tags
  sku: {
    name: 'Consumption'
    capacity: 0
  }
  properties: {
    publisherEmail: apimPublisherEmail
    publisherName: apimPublisherName
  }
}

var acrLoginServer = aiProject.outputs.dependentResources.registry.loginServer
resource acr 'Microsoft.ContainerRegistry/registries@2023-07-01' existing = {
  name: acrName
}

resource sharedUami 'Microsoft.ManagedIdentity/userAssignedIdentities@2023-01-31' = {
  name: sharedUamiName
  location: location
  tags: tags
}

resource sharedUamiAcrPull 'Microsoft.Authorization/roleAssignments@2022-04-01' = {
  scope: acr
  name: guid(resourceGroup().id, acrName, sharedUamiName, '7f951dda-4ed3-4680-a7ca-43fe172d538d')
  properties: {
    principalId: sharedUami.properties.principalId
    principalType: 'ServicePrincipal'
    roleDefinitionId: subscriptionResourceId('Microsoft.Authorization/roleDefinitions', '7f951dda-4ed3-4680-a7ca-43fe172d538d')
  }
}

resource managedEnvironment 'Microsoft.App/managedEnvironments@2024-10-02-preview' = {
  name: managedEnvironmentName
  location: location
  tags: tags
  properties: {
    workloadProfiles: [
      {
        name: 'Consumption'
        workloadProfileType: 'Consumption'
      }
    ]
  }
}

resource mcpApp 'Microsoft.App/containerApps@2024-10-02-preview' = {
  name: mcpAppName
  location: location
  tags: union(tags, {
    'azd-service-name': 'genie-pricing-mcp'
  })
  identity: {
    type: 'UserAssigned'
    userAssignedIdentities: {
      '${sharedUami.id}': {}
    }
  }
  properties: {
    managedEnvironmentId: managedEnvironment.id
    configuration: {
      activeRevisionsMode: 'Single'
      ingress: {
        external: true
        targetPort: 8080
        transport: 'auto'
        allowInsecure: false
      }
      registries: [
        {
          server: acrLoginServer
          identity: sharedUami.id
        }
      ]
    }
    template: {
      containers: [
        {
          name: 'genie-pricing-mcp'
          image: placeholderImage
          probes: [
            {
              type: 'Liveness'
              httpGet: {
                path: '/healthz'
                port: 8080
              }
              initialDelaySeconds: 10
              periodSeconds: 10
            }
            {
              type: 'Readiness'
              httpGet: {
                path: '/healthz'
                port: 8080
              }
              initialDelaySeconds: 5
              periodSeconds: 5
            }
          ]
          env: [
            {
              name: 'AZURE_CLIENT_ID'
              value: sharedUami.properties.clientId
            }
            {
              name: 'APIM_BASE_URL'
              value: effectiveApimBaseUrl
            }
            {
              name: 'APIM_SCOPE'
              value: apimScope
            }
            {
              name: 'DATABRICKS_WORKSPACE_URL'
              value: databricksWorkspaceUrl
            }
            {
              name: 'DATABRICKS_GENIE_SPACE'
              value: databricksGenieSpaceName
            }
            {
              name: 'DATABRICKS_GENIE_SPACE_ID'
              value: '01f16ef98a0d1dd484eefba1668d8209'
            }
            {
              name: 'PORT'
              value: '8080'
            }
          ]
          resources: {
            cpu: json('1.0')
            memory: '2Gi'
          }
        }
      ]
      scale: {
        minReplicas: 1
        maxReplicas: 1
      }
    }
  }
  dependsOn: [
    sharedUamiAcrPull
  ]
}

resource workspaceApp 'Microsoft.App/containerApps@2024-10-02-preview' = {
  name: workspaceAppName
  location: location
  tags: union(tags, {
    'azd-service-name': 'workspace'
  })
  identity: {
    type: 'UserAssigned'
    userAssignedIdentities: {
      '${sharedUami.id}': {}
    }
  }
  properties: {
    managedEnvironmentId: managedEnvironment.id
    configuration: {
      activeRevisionsMode: 'Single'
      ingress: {
        external: true
        targetPort: 80
        transport: 'auto'
        allowInsecure: false
      }
      registries: [
        {
          server: acrLoginServer
          identity: sharedUami.id
        }
      ]
    }
    template: {
      containers: [
        {
          name: 'workspace'
          image: placeholderImage
          resources: {
            cpu: json('0.5')
            memory: '1Gi'
          }
        }
      ]
      scale: {
        minReplicas: 1
        maxReplicas: 1
      }
    }
  }
  dependsOn: [
    sharedUamiAcrPull
  ]
}

output AZURE_AI_ACCOUNT_ID string = aiProject.outputs.accountId
output AZURE_AI_PROJECT_ID string = aiProject.outputs.projectId
output AZURE_AI_FOUNDRY_PROJECT_ID string = aiProject.outputs.projectId
output AZURE_AI_ACCOUNT_NAME string = aiProject.outputs.aiServicesAccountName
output AZURE_AI_PROJECT_NAME string = aiProject.outputs.projectName
output AZURE_AI_PROJECT_ENDPOINT string = aiProject.outputs.AZURE_AI_PROJECT_ENDPOINT
output FOUNDRY_PROJECT_ENDPOINT string = aiProject.outputs.FOUNDRY_PROJECT_ENDPOINT
output AZURE_OPENAI_ENDPOINT string = aiProject.outputs.AZURE_OPENAI_ENDPOINT
output APPLICATIONINSIGHTS_CONNECTION_STRING string = aiProject.outputs.APPLICATIONINSIGHTS_CONNECTION_STRING
output APPLICATIONINSIGHTS_RESOURCE_ID string = aiProject.outputs.APPLICATIONINSIGHTS_RESOURCE_ID
output AZURE_AI_PROJECT_ACR_CONNECTION_NAME string = aiProject.outputs.dependentResources.registry.connectionName
output AZURE_CONTAINER_REGISTRY_ENDPOINT string = acrLoginServer
output AZURE_AI_SEARCH_CONNECTION_NAME string = aiProject.outputs.dependentResources.search.connectionName
output AZURE_AI_SEARCH_SERVICE_NAME string = aiProject.outputs.dependentResources.search.serviceName
output POLICY_LOOKUP_SEARCH_CONNECTION_NAME string = aiProject.outputs.dependentResources.search.connectionName
output POLICY_LOOKUP_SEARCH_SERVICE_NAME string = aiProject.outputs.dependentResources.search.serviceName
output APIM_BASE_URL string = effectiveApimBaseUrl
output APIM_SERVICE_NAME string = apim.name
output GENIE_PRICING_MCP_URL string = 'https://${mcpApp.properties.configuration.ingress.fqdn}'
output WORKSPACE_URL string = 'https://${workspaceApp.properties.configuration.ingress.fqdn}'
output SHARED_UAMI_CLIENT_ID string = sharedUami.properties.clientId
output SHARED_UAMI_RESOURCE_ID string = sharedUami.id
output CONTAINER_APPS_ENVIRONMENT_NAME string = managedEnvironment.name
