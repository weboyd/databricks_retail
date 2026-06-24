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
COPY requirements.txt ./
RUN pip install --no-cache-dir -r requirements.txt

COPY genie_pricing_mcp/ ./genie_pricing_mcp/
COPY server.py ./

EXPOSE 8080

CMD ["python", "server.py"]
