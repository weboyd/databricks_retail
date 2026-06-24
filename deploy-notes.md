# Deployment Notes

## Scope

This is a minimal `threadlight-deploy` style scaffold for a **demo-sandbox** deployment in **swedencentral** targeting **databricks_retail_poc**.

## Services

- Foundry hosted agent from `src/agent/`
- MCP ACA facade from `src/mcp/`
- Static workspace ACA from `src/workspace/`
- Foundry account/project, ACR, App Insights, and Azure AI Search from `infra/`

## Deploy prerequisites

1. Install Azure CLI and Azure Developer CLI.
2. Install the hosted-agent extension:
   - `azd extension install azure.ai.agents`
3. Authenticate both chains:
   - `az login --tenant <tenant-id>`
   - `azd auth login --tenant-id <tenant-id>`
4. Set tenant values in the azd environment:
   - `azd env set AZURE_TENANT_ID <tenant-id>`
   - optional override: `azd env set APIM_BASE_URL https://<your-apim-host>`
   - optional override: `azd env set APIM_SCOPE api://<app-id>/.default`
5. If local `azd ai agent invoke` fails with `CERTIFICATE_VERIFY_FAILED`, set the CA bundle before invoking:
   - PowerShell: `$env:SSL_CERT_FILE=(python -c "import certifi; print(certifi.where())")`
   - PowerShell: `$env:REQUESTS_CA_BUNDLE=$env:SSL_CERT_FILE`

## Deploy

```powershell
azd up
```

Pinned defaults live in `infra/main.parameters.json`:

- deployment target: `demo-sandbox`
- location: `swedencentral`
- resource group: `databricks_retail_poc`
- Foundry account: `ibmarketpricingfdry`
- Foundry project: `ib-market-pricing`

## Smoke test

- `python tests\invoke_agent.py`
- or `azd ai agent invoke "Show me the latest vape pricing trend in the UK"`

## Explicit TODOs / blockers

1. APIM is now provisioned in the same resource group, but the APIM API/backend/policy that fronts Databricks Genie still needs to be configured after deploy.
2. `policy_lookup` is only scaffolded at the Azure AI Search / connection layer. Foundry IQ content bootstrap and tool exposure remain tenant-side setup.
3. `gpt-5.4` availability and quota in `swedencentral` must be verified before `azd up`.
4. The workspace UI is intentionally a static launch surface, not a fully authenticated browser chat client.
5. The shared UAMI still needs the correct `AcrPull` assignment on the provisioned ACR plus the tenant-specific APIM and Databricks authorization path.
