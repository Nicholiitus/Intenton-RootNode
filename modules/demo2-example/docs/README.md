# intent:demo2.example

Purpose: TODO  
Atomic Intent: intent:demo2.example

Interface:
- Inputs: TODO
- Outputs: TODO
SLOs: TODO
Policies: TODO

Auth & Tokens:
- If this intent calls external domains, add them to tools/auth.json under domainTokens and run ./tools/auth-login.ps1 locally.
- Tokens resolve from ENV or SecretManagement using the pattern: <DOMAIN> => ENV KEY: UPPERCASE_NONALNUM_AS_UNDERSCORE + _TOKEN (e.g., api.example.com -> API_EXAMPLE_COM_TOKEN).
