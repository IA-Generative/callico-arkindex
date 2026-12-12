#!/usr/bin/env bash
# Regenere les certificats de developpement Traefik (CA + certificat
# traefik.localhost). Les cles privees ne sont plus versionnees : voir
# .gitignore. Le dossier callico-bck/traefik/certs a le meme besoin.
#
# Usage :
#   ./install/gen-dev-certs.sh [dossier_cibles]
#   Dossier par défaut : <racine_du_repo>/callico/traefik/certs
#   Variables : CERT_DAYS (validité, défaut 3650 jours)
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
CERTS_DIR="${1:-${REPO_ROOT}/callico/traefik/certs}"
DAYS="${CERT_DAYS:-3650}"

command -v openssl >/dev/null 2>&1 || { echo "openssl est requis" >&2; exit 1; }
mkdir -p "${CERTS_DIR}"

echo "Génération CA + certificat de dev dans : ${CERTS_DIR}"

# CA de développement (remplace l'ancienne CA de dev si présente)
openssl req -x509 -newkey rsa:4096 -nodes \
  -keyout "${CERTS_DIR}/ca.key" -out "${CERTS_DIR}/ca.pem" \
  -days "${DAYS}" \
  -subj "/C=FR/O=Callico Dev/CN=Callico Development CA" >/dev/null 2>&1

# Certificat serveur traefik.localhost signé par la CA de dev
openssl req -newkey rsa:2048 -nodes \
  -keyout "${CERTS_DIR}/default.key" -out "${CERTS_DIR}/default.csr" \
  -subj "/C=FR/O=Callico Dev/CN=traefik.localhost" >/dev/null 2>&1

cat > "${CERTS_DIR}/san.cnf" <<'EOF'
subjectAltName=DNS:traefik.localhost,DNS:localhost,DNS:callico.localhost,IP:127.0.0.1
EOF

openssl x509 -req -in "${CERTS_DIR}/default.csr" \
  -CA "${CERTS_DIR}/ca.pem" -CAkey "${CERTS_DIR}/ca.key" -CAcreateserial \
  -out "${CERTS_DIR}/default.crt" -days "${DAYS}" \
  -extfile "${CERTS_DIR}/san.cnf" >/dev/null 2>&1

rm -f "${CERTS_DIR}/default.csr" "${CERTS_DIR}/san.cnf" "${CERTS_DIR}/ca.srl"
chmod 600 "${CERTS_DIR}/ca.key" "${CERTS_DIR}/default.key"

echo "OK : ca.pem / default.crt / default.key générés (${DAYS} jours)."
echo "Rappel : *.key reste hors git (regénérer après chaque clone)."