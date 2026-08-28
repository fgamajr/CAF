#!/usr/bin/env bash
# Idempotent development-environment bootstrap for the CAF-FINAL indexer/search tooling.
# Safe to re-run: creates the Python venv, installs dependencies, and provisions a
# local single-node Elasticsearch (native tarball, since the Cloud Agent VM has no Docker).
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$REPO_ROOT"

ES_VERSION="${ES_VERSION:-8.15.3}"
ES_HOME=".local/elasticsearch-${ES_VERSION}"

echo "==> Ensuring python3-venv is available"
if ! python3 -c "import ensurepip" >/dev/null 2>&1; then
  if command -v sudo >/dev/null 2>&1; then
    sudo apt-get update -qq
    sudo apt-get install -y -qq python3-venv python3-pip
  else
    apt-get update -qq && apt-get install -y -qq python3-venv python3-pip
  fi
fi

echo "==> Creating/refreshing Python virtualenv (.venv)"
if [ ! -x ".venv/bin/python" ]; then
  python3 -m venv .venv
fi
# shellcheck disable=SC1091
. .venv/bin/activate
python -m pip install --upgrade pip
pip install -r requirements-indexing.txt

echo "==> Provisioning local Elasticsearch ${ES_VERSION} (native, single-node)"
if [ ! -d "$ES_HOME" ]; then
  mkdir -p .local
  curl -fsSL -o .local/es.tar.gz \
    "https://artifacts.elastic.co/downloads/elasticsearch/elasticsearch-${ES_VERSION}-linux-x86_64.tar.gz"
  tar -xzf .local/es.tar.gz -C .local
  rm -f .local/es.tar.gz
  {
    echo "discovery.type: single-node"
    echo "xpack.security.enabled: false"
    echo "xpack.security.http.ssl.enabled: false"
    echo "network.host: 127.0.0.1"
    echo "http.port: 9200"
  } >> "$ES_HOME/config/elasticsearch.yml"
fi

echo "==> Install complete."
echo "    - Activate the venv:   source .venv/bin/activate"
echo "    - Elasticsearch runs from the 'elasticsearch' terminal defined in .cursor/environment.json"
echo "    - Full indexing/search needs GEMINI_API_KEY (add it as a secret or in .env)."
