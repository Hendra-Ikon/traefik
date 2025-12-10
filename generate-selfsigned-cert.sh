#!/bin/bash

# Script untuk generate self-signed certificate untuk development/testing

set -e

CERT_DIR="certs"
CERT_NAME="selfsigned"
DAYS=365
KEY_SIZE=2048

echo "🔐 Generate Self-Signed Certificate"
echo "===================================="
echo ""

# Create certs directory if not exists
mkdir -p "$CERT_DIR"

# Get domain from user or use default
read -p "Enter domain name (default: localhost): " DOMAIN
DOMAIN=${DOMAIN:-localhost}

echo ""
echo "📝 Generating certificate for: $DOMAIN"
echo ""

# Generate private key
echo "1. Generating private key..."
openssl genrsa -out "$CERT_DIR/$CERT_NAME.key" $KEY_SIZE
chmod 600 "$CERT_DIR/$CERT_NAME.key"
echo "   ✅ Private key created: $CERT_DIR/$CERT_NAME.key"

# Generate certificate
echo "2. Generating certificate..."
openssl req -new -x509 -key "$CERT_DIR/$CERT_NAME.key" \
  -out "$CERT_DIR/$CERT_NAME.crt" \
  -days $DAYS \
  -subj "/CN=$DOMAIN" \
  -addext "subjectAltName=DNS:$DOMAIN,DNS:*.$DOMAIN,DNS:localhost,DNS:*.localhost,IP:127.0.0.1"

echo "   ✅ Certificate created: $CERT_DIR/$CERT_NAME.crt"
echo ""

# Display certificate info
echo "📋 Certificate Information:"
echo "=========================="
openssl x509 -in "$CERT_DIR/$CERT_NAME.crt" -noout -text | grep -A 2 "Subject:"
openssl x509 -in "$CERT_DIR/$CERT_NAME.crt" -noout -dates
echo ""

echo "✅ Certificate generated successfully!"
echo ""
echo "📝 Next steps:"
echo "1. Uncomment TLS configuration in traefik.yml:"
echo "   entryPoints:"
echo "     https:"
echo "       address: \":443\""
echo "       tls:"
echo "         certificates:"
echo "           - certFile: \"/certs/$CERT_NAME.crt\""
echo "             keyFile: \"/certs/$CERT_NAME.key\""
echo ""
echo "2. Restart Traefik:"
echo "   docker-compose restart"
echo ""

