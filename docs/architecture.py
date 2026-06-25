from diagrams import Diagram
from diagrams.azure.compute import AppServices
from diagrams.azure.database import SQLDatabases
from diagrams.azure.ai import CognitiveServices
from diagrams.azure.integration import ServiceBus

with Diagram(
    "AI Chatbot Architecture",
    filename="docs/output/architecture",
    outformat="svg",
    show=False
):
    chatbot = AppServices("Teams / M365 Copilot")
    ai = CognitiveServices("Azure Foundry Agent")
    bus = ServiceBus("Eventing")
    data = SQLDatabases("Databricks Unity Catalog")

    chatbot >> ai >> bus >> data