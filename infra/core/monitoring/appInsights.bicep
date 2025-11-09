targetScope = 'resourceGroup'

@minLength(1)
param name string

@minLength(1)
param type string 

@minLength(1)
param location string 

param requestSource string = ''
param workspaceResourceId string = ''
@description('When true a Log Analytics workspace will be created in this resource group and linked to the Application Insights instance')
param createWorkspace bool = true
param workspaceName string = ''
param tags object = {}

var computedWorkspaceName = workspaceName == '' ? '${name}-law' : workspaceName

// If requested, create a Log Analytics workspace in this resource group
resource law 'Microsoft.OperationalInsights/workspaces@2021-06-01' = if (createWorkspace) {
  name: computedWorkspaceName
  location: location
  tags: tags
  properties: {
    retentionInDays: 30
    sku: {
      name: 'PerGB2018'
    }
  }
}

// Determine which workspace resource id to use for App Insights
var effectiveWorkspaceResourceId = createWorkspace ? law.id : (workspaceResourceId == '' ? '' : workspaceResourceId)

var baseProps = {
  Application_Type: type
}

var optionalProps = union(
  (requestSource == '' ? {} : { Request_Source: requestSource }),
  (effectiveWorkspaceResourceId == '' ? {} : { WorkspaceResourceId: effectiveWorkspaceResourceId })
)

resource appInsights 'Microsoft.Insights/components@2020-02-02' = {
  name: name
  location: location
  tags: tags
  kind: 'other'
  properties: union(baseProps, optionalProps)
}

output connectionString string = appInsights.properties.ConnectionString
output workspaceId string = effectiveWorkspaceResourceId