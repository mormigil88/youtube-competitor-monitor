FROM docker.n8n.io/n8nio/n8n:latest
# Healthcheck (optional)
HEALTHCHECK --interval=30s --timeout=10s CMD node -e "process.exit(require('fs').existsSync('/home/node/.n8n')?0:1)"
