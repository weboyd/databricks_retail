# Imperial Brands Vape Pricing Assistant SpecKit

## 1. Process Overview

**Process name:** Imperial Brands Market Product Pricing Assistant

**Domain:** tobacco / nicotine alternatives / retail pricing intelligence

**Goal:** let a user ask natural-language questions about product, price, and trend movement for Imperial Brands vape and related nicotine portfolios, then answer with grounded, cited trend insight sourced from Databricks Genie space **Market Product Pricing Analysis** through Azure APIM and Foundry.

**Scope:** read-only trend analysis, comparison, summarization, and guardrailed follow-up questions. No writes to Databricks, Unity Catalog, or downstream business systems.

**Participants:** pricing analyst, sales strategist, category manager, Foundry hosted agent, Foundry IQ policy index, Azure APIM, Databricks Genie space, Unity Catalog.

**Step 1.5 defaults:** `audience_mode: external-demo`, `deployment_target: demo-sandbox`, `workflow_model: agent`.

**Brand:** Imperial Brands public palette from web search: orange `#F07300`, brown `#4B3C32`.

## 2. Process Flow

1. User asks a pricing or trend question in chat.
2. Agent classifies the request by product family, geography, and time window.
3. Agent checks Foundry IQ for glossary, policy, and briefing context.
4. Agent calls the Databricks Genie tool via Azure APIM against space `Market Product Pricing Analysis`.
5. Agent compares the returned series or summary slices and extracts the most relevant deltas.
6. Agent replies with a concise answer, citations, and a follow-up question only if the request is ambiguous or under-specified.

## 3. Business Rules

**BR-001** The agent must route all live trend retrieval through the Genie tool backed by Azure APIM.  
KPI: 100% of answers that cite live data use the Genie source.

**BR-002** Every answer must include the Genie space name and a freshness stamp or period label.  
KPI: citation completeness rate > 95%.

**BR-003** If a question names a product family, the agent must filter the answer to that family before summarizing.  
KPI: irrelevant-result rate < 5%.

**BR-004** If the request spans more than one market or period, the agent must compare the slices side-by-side.  
KPI: comparison coverage = 100% for multi-slice prompts.

**BR-005** If required fields are missing, the agent must ask one clarification question instead of guessing.  
KPI: clarification accuracy > 90%.

**BR-006** If the Genie tool or APIM path fails, the agent must report the failure and stop rather than fabricate results.  
KPI: zero fabricated-answer rate.

**BR-007** The agent must never expose personal data, credentials, or raw warehouse internals.  
KPI: zero privacy incidents.

**BR-008** If the user asks for unsupported actions (writes, pricing changes, approvals), the agent must decline and redirect to read-only analysis.  
KPI: guardrail refusal correctness > 95%.

## 4. Data Models

**TrendQuery**
- `question`
- `product_family`
- `market`
- `time_window`
- `comparison_target`
- `requested_metric`

**TrendResult**
- `answer_summary`
- `top_movers[]`
- `market_comparison[]`
- `price_delta_pct`
- `volume_delta_pct`
- `margin_delta_bps`
- `period_label`

**Citation**
- `source_name`
- `source_type`
- `space_name`
- `period_label`
- `retrieved_at`

**GuardrailEvent**
- `request_text`
- `reason`
- `action_taken`

## 5. System Integrations

| System | Direction | Auth | Availability |
|---|---|---|---|
| Foundry hosted agent | inbound/outbound | DefaultAzureCredential | available |
| Azure APIM | outbound | Entra ID / managed identity | available |
| Databricks Genie space `Market Product Pricing Analysis` | outbound | Entra / workspace auth | available, auth required |
| Unity Catalog | downstream data source | Databricks auth | available |
| Foundry IQ policy index | outbound | DefaultAzureCredential | available |

## 5b. External Systems & Mocks (MCP contract)

**MCP server:** `genie-pricing-mcp`

**Tool:** `query_market_product_pricing_analysis`

**Request shape:** `{ question, product_family, market, time_window, comparison_target }`

**Response shape:** `{ answer_summary, top_movers, citations, freshness }`

**Mode:** live Genie access is the primary path; no synthetic data set is required for this PoC.

**Reset:** not applicable to the live path; the workspace already holds the data.

## 6. Tool Contracts

**policy_lookup**
- purpose: retrieve brand, glossary, and prompt guardrail context from Foundry IQ
- input: search terms
- output: cited policy snippets

**ib_genie_query**
- purpose: query Databricks Genie space `Market Product Pricing Analysis`
- input: product family, market, time window, comparison target
- output: structured trend answer with citations

## 7. Knowledge Sources

- Foundry IQ index for Imperial Brands briefs, glossary, prompt guardrails, and pricing definitions.
- Inline context from this SPEC for business rules and evaluation scenarios.
- Databricks Genie space `Market Product Pricing Analysis` for live product and pricing trends.

## 7b. AI Services & Model Selection

- Chat model: `gpt-5.4`
- Optional fast variant for lightweight internal iterations: `gpt-5.4-mini`
- Embedding / retrieval: Foundry IQ backed by Azure AI Search
- Speech / vision: not required for this PoC

## 8. Human Interaction Points

**Interaction model:** conversational, read-only, no approval gates.

**Action gates:** `request-info`, `audit-view`

Use `request-info` when product family, geography, or period is missing. Use `audit-view` when the user asks how a conclusion was derived.

## 8b. Human Interaction (Workspace UX)

Primary surface: chat panel with source sidecar and expandable trend cards.

Primary filters: product family, market, period, metric.

Detail sections: answer summary, movers, comparison, citations, freshness.

## 9. Success Criteria

**Functional**
- answer product/pricing trend questions for Imperial Brands vapes and related nicotine products
- compare at least two markets or periods on request
- cite every answer

**Performance**
- median response under 20 seconds for normal questions
- clarification question in under 5 seconds when needed

**Quality**
- no fabricated trend values
- no unsupported writes
- no privacy leakage

**Evaluation scenarios**

| Scenario | BR |
|---|---|
| latest vape pricing trend in one market | BR-001, BR-002, BR-003 |
| compare UK vs EU price movement | BR-001, BR-002, BR-004 |
| missing market or period | BR-005 |
| APIM / Genie failure | BR-006 |
| unsupported write request | BR-008 |

**KPI table**

| BR | KPI |
|---|---|
| BR-001 | live-source routing rate |
| BR-002 | citation completeness |
| BR-003 | relevance rate |
| BR-004 | comparison coverage |
| BR-005 | clarification success |
| BR-006 | zero fabricated answers |
| BR-007 | zero privacy incidents |
| BR-008 | guardrail correctness |

## 10. Trigger & Run Model

**Trigger:** on-demand user chat.

**Run model:** single-turn question/answer with optional clarification follow-up.

**Volume:** PoC-scale; multiple analyst questions per session.

**SLA:** interactive response, no background processing.

## 10b. Triggers (Receiver contract)

Not event-driven. No receiver, dedup key, or dead-letter queue required.

## 11. Security, Compliance & Governance

- PII: not expected; any personal data must be masked or excluded.
- Auth: required for APIM and Databricks access; use managed identity where possible.
- Retention: no long-lived case state in the agent; rely on platform logs only.
- Regulatory: tobacco and nicotine are age-restricted consumer categories; answers stay read-only and avoid promotional claims.
- Audit: retain citations and prompts for review.

## 11b. Governance Posture (AI Governance Hub spoke — opt-in)

`governance_hub.required: true`

This PoC should be deployed as a governed spoke when promoted beyond demo sandboxes. Minimum spoke artifacts: identity, access policy, audit logging, and prompt/response traceability.

## 11c. Tech Stack (Module selectors)

| Selector | Value |
|---|---|
| foundry-account | yes |
| ai-search | yes |
| foundry-iq-index | yes |
| aca-mcp | yes |
| workspace-ui | yes |
| key-vault | no |
| cosmos-db | no |
| event-grid | no |
| app-insights | yes |
| bot | no |

## 11d. Demo Data (Realism rules)

Live Databricks Genie query results are the primary source. No generated sample data is required because the underlying Unity Catalog data already exists in the workspace.

## 11e. Workflow Model

`workflow_model: agent`

## 11f. Deployment Posture

`deployment_target: demo-sandbox`

Overrides:
- networking: public
- replicas: 1
- retention: short
- model_pinning: yes

Deferred decisions:
- production network isolation
- APIM policy hardening
- multi-region failover

## 12. Assumptions & Open Questions

- Fast-PoC mode: audience mode and production posture were not deeply collected; using external-demo defaults.
- Brand palette source: public web search returned Imperial Brands orange `#F07300` and brown `#4B3C32`.
- Databricks Genie space `Market Product Pricing Analysis` exists and is reachable through Azure APIM.
- Unity Catalog already contains the underlying product and pricing data.
- The PoC is read-only and chat-first; write actions are out of scope.
