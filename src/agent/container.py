from __future__ import annotations

import asyncio
import json
import logging
import os
import re
from pathlib import Path
from typing import Any

from agent_framework import Agent, SkillsProvider
from agent_framework.foundry import FoundryChatClient
from agent_framework_foundry_hosting import ResponsesHostServer
from azure.identity.aio import DefaultAzureCredential
from dotenv import load_dotenv

load_dotenv()

ROOT = Path(__file__).parent
LOGGER = logging.getLogger(__name__)
ENV_PATTERN = re.compile(r"\$\{([A-Z0-9_]+)\}")


def _configure_ca_bundle() -> None:
    truststore_ready = False
    try:
        import truststore

        truststore.inject_into_ssl()
        LOGGER.info("Injected system trust store for outbound TLS.")
        truststore_ready = True
    except Exception as exc:  # noqa: BLE001
        LOGGER.warning("Skipping trust store injection: %s", exc)

    if truststore_ready:
        for name in ("SSL_CERT_FILE", "REQUESTS_CA_BUNDLE", "CURL_CA_BUNDLE", "AZURE_CA_BUNDLE"):
            os.environ.pop(name, None)
        return

    try:
        import certifi

        ca_bundle = certifi.where()
    except Exception as exc:  # noqa: BLE001
        LOGGER.warning("Skipping CA bundle configuration: %s", exc)
        return

    os.environ.setdefault("SSL_CERT_FILE", ca_bundle)
    os.environ.setdefault("REQUESTS_CA_BUNDLE", ca_bundle)
    os.environ.setdefault("CURL_CA_BUNDLE", ca_bundle)
    os.environ.setdefault("AZURE_CA_BUNDLE", ca_bundle)


def _init_telemetry() -> None:
    connection_string = os.environ.get("APPLICATIONINSIGHTS_CONNECTION_STRING")
    if not connection_string:
        LOGGER.info("Application Insights connection string not set; telemetry disabled.")
        return

    try:
        from azure.monitor.opentelemetry import configure_azure_monitor

        configure_azure_monitor(connection_string=connection_string)
    except Exception as exc:  # noqa: BLE001
        LOGGER.warning("Skipping telemetry initialization: %s", exc)


def _expand_env(value: str) -> str:
    return ENV_PATTERN.sub(lambda match: os.environ.get(match.group(1), ""), value)


def _load_json(path: Path) -> dict[str, Any]:
    return json.loads(path.read_text(encoding="utf-8"))


def _load_instructions() -> str:
    instructions = (ROOT / "copilot-instructions.md").read_text(encoding="utf-8").strip()
    config = _load_json(ROOT / "config" / "imperial-brands-pricing.json")
    tool_list = ", ".join(config.get("tools", [])) or "policy_lookup, ib_genie_query"
    runtime_defaults = [
        "## Runtime defaults",
        f"- Agent name: {config.get('name', 'imperial-brands-market-pricing-assistant')}",
        f"- Preferred tools: {tool_list}",
        f"- Default surface: {config.get('default_surface', 'Foundry playground')}",
        f"- Max turns: {config.get('max_turns', 3)}",
        "- Databricks workspace URL is supplied as an environment variable for traceability only.",
    ]
    return instructions + "\n\n" + "\n".join(runtime_defaults)


def _load_mcp_servers() -> list[dict[str, str]]:
    config_path = ROOT / "mcp-config.json"
    if not config_path.exists():
        LOGGER.warning("No mcp-config.json found; continuing without remote MCP tools.")
        return []

    document = _load_json(config_path)
    servers_node = document.get("servers", {})
    if isinstance(servers_node, list):
        entries = [(item.get("name", "mcp-server"), item) for item in servers_node if isinstance(item, dict)]
    else:
        entries = list(servers_node.items())

    servers: list[dict[str, str]] = []
    for name, entry in entries:
        if not isinstance(entry, dict):
            continue
        if entry.get("type") != "http":
            LOGGER.info("Skipping non-HTTP MCP config for %s", name)
            continue
        url = _expand_env(str(entry.get("url", ""))).rstrip("/")
        if not url:
            LOGGER.warning("Skipping MCP server %s because its URL resolved to empty.", name)
            continue
        servers.append({"name": name, "url": url})
    return servers


def main() -> None:
    logging.basicConfig(
        level=os.environ.get("LOG_LEVEL", "INFO"),
        format="%(asctime)s %(levelname)s %(name)s %(message)s",
    )
    _configure_ca_bundle()
    _init_telemetry()

    credential = DefaultAzureCredential(exclude_interactive_browser_credential=True)
    try:
        project_endpoint = os.environ.get("FOUNDRY_PROJECT_ENDPOINT") or os.environ["AZURE_AI_PROJECT_ENDPOINT"]
        model_name = os.environ["AZURE_AI_MODEL_DEPLOYMENT_NAME"]
        client = FoundryChatClient(
            project_endpoint=project_endpoint,
            model=model_name,
            credential=credential,
        )

        mcp_tools = [
            client.get_mcp_tool(
                name=server["name"],
                url=server["url"],
                approval_mode="never_require",
            )
            for server in _load_mcp_servers()
        ]

        skills_provider = SkillsProvider.from_paths(skill_paths=ROOT / "skills")
        agent = Agent(
            client=client,
            instructions=_load_instructions(),
            tools=mcp_tools,
            context_providers=[skills_provider],
            default_options={"store": False},
        )

        ResponsesHostServer(agent).run()
    finally:
        asyncio.run(credential.close())


if __name__ == "__main__":
    main()
