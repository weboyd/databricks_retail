FROM mcr.microsoft.com/oryx/python:3.12

WORKDIR /app
COPY index.html ./
COPY styles.css ./
COPY README.md ./

EXPOSE 80

CMD ["python", "-m", "http.server", "80", "--directory", "/app"]
