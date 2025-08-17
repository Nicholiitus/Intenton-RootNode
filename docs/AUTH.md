# Auth and Domain Tokens

This repository supports secure, provider-agnostic auth flows and a simple domain-token convention.

## Providers

- Azure: device/browser via `az login`
- GitHub: web auth via `gh auth login`
- GCP: browser device via `gcloud auth login`
- AWS: SSO via `aws sso login`

Use `./tools/auth-login.ps1` to trigger logins based on `tools/auth.json`.

Example `tools/auth.json`:

```json
{
  "providers": ["azure", "github"],
  "domainTokens": ["api.example.com", "service.foo.local"]
}
```

## Domain Tokens

For a domain like `api.example.com`, the resolved key is `API_EXAMPLE_COM_TOKEN`.
The loader looks in:

1. Process/User/Machine environment variables
2. SecretManagement (SecretStore) with the same key

Set a token (local example):

- PowerShell: `$env:API_EXAMPLE_COM_TOKEN = 'your-token'`
- Or persist with SecretManagement: `Set-Secret -Name API_EXAMPLE_COM_TOKEN -Secret 'your-token'`

## CI/CD Best Practices

- Prefer OIDC: workflows include optional Azure/AWS/GCP OIDC steps; set repository/environment variables to enable.
- Domain token policy: CI checks `tools/auth.json` domainTokens and fails if any are missing.
- Local runs: `./accelerate.ps1 -Auth` will run auth-login and a non-fatal token policy check.
