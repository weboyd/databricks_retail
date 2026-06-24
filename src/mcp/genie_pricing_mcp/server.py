from __future__ import annotations

import json
import logging
import os
import time
import urllib.request
from typing import Any
from urllib.error import HTTPError

from azure.identity import DefaultAzureCredential
from fastmcp import FastMCP

SPACE_NAME = os.environ.get("DATABRICKS_GENIE_SPACE", "Market Product Pricing Analysis")
WORKSPACE_URL = os.environ.get(
    "DATABRICKS_WORKSPACE_URL",
    "https://adb-7405611312662438.18.azuredatabricks.net/?o=7405611312662438",
).split("?", 1)[0].rstrip("/")
SPACE_ID = os.environ.get("DATABRICKS_GENIE_SPACE_ID", "01f16ef98a0d1dd484eefba1668d8209")
LOGGER = logging.getLogger(__name__)
mcp = FastMCP("genie-pricing-mcp", json_response=True)


def _databricks_token() -> str:
    scope = os.environ.get("DATABRICKS_AAD_SCOPE", "2ff814a6-3304-4ab8-85cb-cd0e6f879c1d/.default")
    credential = DefaultAzureCredential(exclude_interactive_browser_credential=True)
    return credential.get_token(scope).token


def _db_headers() -> dict[str, str]:
    return {
        "Authorization": f"Bearer {_databricks_token()}",
        "Content-Type": "application/json",
    }


def _request_json(method: str, path: str, body: dict[str, Any] | None = None) -> dict[str, Any]:
    request = urllib.request.Request(
        f"{WORKSPACE_URL}{path}",
        data=None if body is None else json.dumps(body).encode("utf-8"),
        headers=_db_headers(),
        method=method,
    )
    with urllib.request.urlopen(request, timeout=30) as response:
        return json.loads(response.read().decode("utf-8"))


def _extract_result(message: dict[str, Any]) -> dict[str, Any]:
    attachments = message.get("attachments") or []
    query = None
    text_response = None
    for attachment in attachments:
        if query is None and isinstance(attachment, dict) and attachment.get("query"):
            query = attachment["query"]
        if text_response is None and isinstance(attachment, dict) and attachment.get("text"):
            text_response = attachment["text"].get("content") if isinstance(attachment["text"], dict) else attachment["text"]

    query_result = None
    if isinstance(query, dict):
        query_result = query.get("query_result") or query.get("data") or query.get("query_result_metadata")

    return {
        "status": message.get("status"),
        "conversation_id": message.get("conversation_id"),
        "message_id": message.get("id"),
        "sql": (query or {}).get("query") if isinstance(query, dict) else None,
        "columns": (query_result or {}).get("columns") if isinstance(query_result, dict) else None,
        "data": (query_result or {}).get("data") if isinstance(query_result, dict) else None,
        "row_count": (query_result or {}).get("row_count") if isinstance(query_result, dict) else None,
        "query_result": query_result,
        "text_response": text_response,
        "attachments": attachments,
    }


def _format_result(result: dict[str, Any]) -> str:
    payload = {
        "question": result.get("question"),
        "space_id": result.get("space_id"),
        "conversation_id": result.get("conversation_id"),
        "message_id": result.get("message_id"),
        "status": result.get("status"),
        "sql": result.get("sql"),
        "columns": result.get("columns"),
        "data": result.get("data"),
        "row_count": result.get("row_count"),
        "text_response": result.get("text_response"),
        "error": result.get("error"),
    }
    return json.dumps(payload, ensure_ascii=False, indent=2, default=str)


def _build_prompt(
    question: str,
    product_family: str = "",
    market: str = "",
    time_window: str = "",
    comparison_target: str = "",
) -> str:
    prompt_parts = [question.strip()]
    context_parts = [
        "brand attribute: Imperial Brands",
        "use the brand attribute to scope Imperial Brands products; do not ask for brand disambiguation",
        "if the user asks for the latest trend, use the most recent available period or vintage date per product and do not ask a period follow-up unless they explicitly request a comparison",
        f"product family: {product_family}" if product_family else "",
        f"market: {market}" if market else "",
        f"time window: {time_window}" if time_window else "",
        f"comparison target: {comparison_target}" if comparison_target else "",
    ]
    context = "; ".join(part for part in context_parts if part)
    return f"{question.strip()}\n\nContext: {context}" if context else question.strip()


@mcp.tool()
def ib_genie_query(
    question: str,
    product_family: str = "",
    market: str = "",
    time_window: str = "",
    comparison_target: str = "",
) -> str:
    prompt = _build_prompt(
        question=question,
        product_family=product_family,
        market=market,
        time_window=time_window,
        comparison_target=comparison_target,
    )
    start = _request_json(
        "POST",
        f"/api/2.0/genie/spaces/{SPACE_ID}/start-conversation",
        {"content": prompt},
    )
    conversation_id = start["conversation_id"]
    message_id = start["message_id"]

    deadline = time.monotonic() + 180
    while True:
        message = _request_json(
            "GET",
            f"/api/2.0/genie/spaces/{SPACE_ID}/conversations/{conversation_id}/messages/{message_id}",
        )
        status = message.get("status")
        if status in {"COMPLETED", "FAILED", "CANCELLED", "TIMEOUT"}:
            result = _extract_result(message)
            result["question"] = question
            result["space_id"] = SPACE_ID
            result["error"] = message.get("error") or result.get("error")
            return _format_result(result)
        if time.monotonic() >= deadline:
            return _format_result({
                "question": question,
                "space_id": SPACE_ID,
                "conversation_id": conversation_id,
                "message_id": message_id,
                "status": "TIMEOUT",
                "error": "Genie conversation did not complete within 180 seconds.",
            })
        time.sleep(5)
def main() -> None:
    port = int(os.environ.get("PORT", "8080"))
    mcp.run(transport="streamable-http", host="0.0.0.0", port=port)


if __name__ == "__main__":
    main()
