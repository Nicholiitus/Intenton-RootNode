// Placeholder Bicep template for deploying shared resources
targetScope = 'subscription'

@description('Name prefix')
param namePrefix string

// Example: resource group (for illustration only)
resource rg 'Microsoft.Resources/resourceGroups@2021-04-01' = {
  name: '${namePrefix}-agents-rg'
  location: resourceGroup().location
  tags: {
    'owner': 'root-node'
    'purpose': 'agents'
  }
}
