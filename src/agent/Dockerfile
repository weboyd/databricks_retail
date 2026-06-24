FROM mcr.microsoft.com/oryx/python:3.12

WORKDIR /app

RUN grep -RIl "packages.microsoft.com" /etc/apt 2>/dev/null | xargs -r rm -f || true \
    && apt-get update \
    && apt-get install -y --no-install-recommends ca-certificates \
    && update-ca-certificates \
    && rm -rf /var/lib/apt/lists/*

ENV SSL_CERT_FILE=/etc/ssl/certs/ca-certificates.crt \
    REQUESTS_CA_BUNDLE=/etc/ssl/certs/ca-certificates.crt \
    CURL_CA_BUNDLE=/etc/ssl/certs/ca-certificates.crt \
    AZURE_CA_BUNDLE=/etc/ssl/certs/ca-certificates.crt

COPY --from=ghcr.io/astral-sh/uv:0.7 /uv /uvx /bin/

COPY pyproject.toml ./
RUN uv sync --no-dev --no-install-project \
    && rm -rf /root/.cache

COPY container.py ./
COPY copilot-instructions.md ./
COPY agent.yaml ./
COPY config/ ./config/
COPY skills/ ./skills/
COPY mcp-config.json ./

EXPOSE 8088

CMD [".venv/bin/python", "container.py"]
