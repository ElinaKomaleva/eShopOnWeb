targetScope = 'resourceGroup'

@minLength(1)
param name string

@minLength(1)
param type string 

@minLength(1)
param location string 

param requestSource string = ''
param workspaceResourceId string = ''
param tags object = {}

var baseProps = {
  Application_Type: type
}

var optionalProps = union(
  (requestSource == '' ? {} : { Request_Source: requestSource }),
  (workspaceResourceId == '' ? {} : { WorkspaceResourceId: workspaceResourceId })
)

resource appInsights 'Microsoft.Insights/components@2020-02-02' = {
  name: name
  location: location
  tags: tags
  kind: 'other'
  properties: union(baseProps, optionalProps)
}

output connectionString string = appInsights.properties.ConnectionString