#!/bin/bash

# Script untuk deploy certificates ke server
# Usage: ./deploy-certificates.sh user@server:/path/to/traefik/certs

set -e

SERVER_PATH="${1:-user@server:/path/to/traefik/certs}"
CERT_DIR="certs"

echo "🔐 Deploy Certificates ke Server"
echo "================================"
echo ""

# Check if certificates exist
if [ ! -f "$CERT_DIR/maipark.com.crt" ] || [ ! -f "$CERT_DIR/maipark.com.key" ]; then
    echo "❌ Error: Certificate files tidak ditemukan!"
    echo "   Pastikan file berikut ada:"
    echo "   - $CERT_DIR/maipark.com.crt"
    echo "   - $CERT_DIR/maipark.com.key"
    exit 1
fi

echo "📋 Files yang akan di-deploy:"
echo "   - maipark.com.crt"
echo "   - maipark.com.key"
echo ""
echo "📤 Deploy ke: $SERVER_PATH"
echo ""

# Deploy certificates
rsync -avz --progress \
    "$CERT_DIR/maipark.com.crt" \
    "$CERT_DIR/maipark.com.key" \
    "$SERVER_PATH/"

# Set permissions on server
echo ""
echo "🔒 Setting permissions..."
ssh "${SERVER_PATH%%:*}" "chmod 644 ${SERVER_PATH##*:}/maipark.com.crt && chmod 600 ${SERVER_PATH##*:}/maipark.com.key"

echo ""
echo "✅ Certificates berhasil di-deploy!"
echo ""
echo "📝 Next steps di server:"
echo "1. Restart Traefik: docker-compose -f docker-compose.prod.yml restart"
echo "2. Verify certificate: openssl x509 -in certs/maipark.com.crt -noout -subject -dates"

