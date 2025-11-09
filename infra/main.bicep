targetScope = 'subscription'

@minLength(1)
@maxLength(64)
@description('Name of the the environment which is used to generate a short unique hash used in all resources.')
param environmentName string

@minLength(1)
@description('Primary location for all resources')
param primaryLocation string = 'spaincentral'

@minLength(1)
@description('Secondary location for secondary resources')
param secondaryLocation string = 'eastus'

// Optional parameters to override the default azd resource naming conventions. Update the main.parameters.json file to provide values. e.g.,:
// "resourceGroupName": {
//      "value": "myGroupName"
// }
param resourceGroupName string = ''
param webServiceName string = 'ek-cloudx-associate-shop'
param appServicePlanName string = ''
param slotName string = 'test'

var abbrs = loadJsonContent('./abbreviations.json')
var resourceTokenPrimary = toLower(uniqueString(subscription().id, environmentName, primaryLocation))
var tags = { 'azd-env-name': environmentName }

// Organize resources in a resource group
resource rg 'Microsoft.Resources/resourceGroups@2021-04-01' = {
  name: !empty(resourceGroupName) ? resourceGroupName : '${abbrs.resourcesResourceGroups}${environmentName}'
  location: primaryLocation
  tags: tags
}

// Create Application Insights for monitoring
module appInsights './core/monitoring/appinsights.bicep' = {
  name: 'appInsights'
  scope: rg
  params: {
    type: 'api'
    name: '${abbrs.insightsComponents}${toLower(uniqueString(subscription().id, environmentName, primaryLocation))}'
    location: primaryLocation
    tags: union(tags, { 'azd-service-name': 'application-insights' })
  }
}

// Public API
module publicApi './core/host/appservice.bicep' = {
  name: 'public-api'
  scope: rg
  params: {
    name: !empty(webServiceName) ? '${webServiceName}-api' : '${abbrs.webSitesAppService}web-${resourceTokenPrimary}-api'
    location: primaryLocation
    appServicePlanId: publicApiPlan.outputs.id
    runtimeName: 'dotnetcore'
    runtimeVersion: '9.0'
    tags: union(tags, { 'azd-service-name': 'public-api' })
    appSettings: {
      BaseUrls__WebBase: 'https://${webServiceName}-${environmentName}.trafficmanager.net'
      APPLICATIONINSIGHTS_CONNECTION_STRING: appInsights.outputs.connectionString
    }
    allowedOrigins: ['https://${webServiceName}-${environmentName}.trafficmanager.net']
  }
}

// Create an App Service Plan to group applications under the same payment plan and SKU (primary)
module publicApiPlan './core/host/appserviceplan.bicep' = {
  name: 'publicapiplan'
  scope: rg
  params: {
    name: !empty(appServicePlanName) ? '${appServicePlanName}-app' : '${abbrs.webServerFarms}app-${resourceTokenPrimary}'
    location: primaryLocation
    tags: tags
    sku: { 
        name: 'B1'
    }
  }
}
