# Helper to import both auth modules
$moduleRoot = Split-Path -Parent $PSCommandPath
Import-Module (Join-Path $moduleRoot 'Credentials.psm1') -Force
Import-Module (Join-Path $moduleRoot 'Login.psm1') -Force
Export-ModuleMember -Function *