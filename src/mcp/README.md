# Imperial Brands Market Pricing Assistant MCP facade

This folder now contains the ACA-deployable MCP facade for the Imperial Brands pricing assistant.

Current shape:
- `genie_pricing_mcp/server.py` exposes `ib_genie_query`
- `server.py` is the ACA entry point
- transport is remote HTTP at `/mcp`
- authentication stays Entra ID / managed identity only

Set `APIM_BASE_URL` in the azd environment before deploy.
