---
name: market-pricing-chat
description: Use for Imperial Brands pricing trend questions, comparisons, and citation-backed answers. Do not use for write actions, approvals, or non-pricing workflows.
---

# Market Pricing Chat

Implements BR-001 through BR-008.

## Inputs

- user question
- optional product family
- optional market
- optional time window
- optional comparison target

## Outputs

- concise answer summary
- cited trend deltas
- comparison table when needed
- clarification question when data is missing

## Procedure

1. Inspect the question for product family, geography, period, and requested metric.
2. If any required dimension is missing, ask one clarification question.
3. Run `policy_lookup` for guardrails, product naming, and question framing.
4. Run `ib_genie_query` against Databricks Genie space `Market Product Pricing Analysis`.
5. Compare the returned slices and extract the most decision-relevant deltas.
6. Respond with the answer, citations, and period label.
7. If the query path fails, explain the failure and stop.
8. If the user names Imperial Brands, treat that as the brand scope and do not ask for a brand-identification clarification.
9. If the user asks for the latest trend, use the most recent available period or vintage date per product and do not ask a follow-up unless they explicitly request a period comparison.

## Failure behavior

- Missing dimensions -> request-info
- Genie/APIM failure -> report failure
- Unsupported write request -> decline and redirect to analysis

## Idempotency

Read-only. Identical prompts should produce the same retrieval path and comparable answer shape.
