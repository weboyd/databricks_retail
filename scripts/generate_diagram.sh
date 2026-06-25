import subprocess

subprocess.run(["python", "docs/architecture.py"])
subprocess.run([
    "graphviz2drawio",
    "docs/output/architecture.dot",
    "docs/output/architecture.drawio"
])