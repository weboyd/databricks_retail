# Imperial Brands Market Pricing Assistant

Chat assistant PoC for Imperial Brands that answers vape and nicotine product pricing questions from Databricks Genie space `Market Product Pricing Analysis` through Azure APIM and a Foundry agent.

## What it does

- Answers pricing and product trend questions in natural language
- Compares markets, periods, and product families
- Uses Foundry IQ for guardrails and glossary context
- Keeps the experience read-only and citation-backed

## Architecture

Foundry agent -> Azure APIM -> Databricks Genie -> Unity Catalog

Policy context -> Foundry IQ -> agent response

![Infra architecture diagram](docs/output/architecture.png)

## Project files

- `specs/SPEC.md` - business specification
- `specs/manifest.json` - deployment contract
- `AGENTS.md` - runtime guidance
- `src/agent/skills/market-pricing-chat/SKILL.md` - agent procedure
- `specs/demo-deck.html` - customer talk deck
- `specs/prep-guide.html` - seller prep guide

## Notes

- The PoC is designed as a read-only chat flow.
- Live data is expected to come from the existing Unity Catalog-backed Genie space.
- The PoC uses the live Genie space; no generated sample data is needed.
