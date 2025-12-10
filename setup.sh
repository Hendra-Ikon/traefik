#!/bin/bash

# Script untuk setup Traefik

set -e

echo "🚀 Traefik Setup Script"
echo "======================"
echo ""

# Check if docker is running
if ! docker info > /dev/null 2>&1; then
    echo "❌ Docker is not running. Please start Docker first."
    exit 1
fi

# Create network if not exists
if ! docker network ls | grep -q traefik-public; then
    echo "📡 Creating traefik-public network..."
    docker network create traefik-public
    echo "✅ Network created"
else
    echo "✅ Network traefik-public already exists"
fi

# Create directories
echo "📁 Creating directories..."
mkdir -p certs acme dynamic
chmod 600 acme/acme.json 2>/dev/null || touch acme/acme.json && chmod 600 acme/acme.json
echo "✅ Directories created"

# Create .gitkeep for certs
touch certs/.gitkeep

# Check environment files
if [ ! -f .env.dev ]; then
    echo "📝 Creating .env.dev from example..."
    cp .env.dev.example .env.dev
    echo "✅ .env.dev created. Please edit it with your settings."
fi

if [ ! -f .env.prod ]; then
    echo "📝 Creating .env.prod from example..."
    cp .env.prod.example .env.prod
    echo "✅ .env.prod created. Please edit it with your settings."
fi

echo ""
echo "✅ Setup complete!"
echo ""
echo "Next steps:"
echo "1. Edit .env.dev or .env.prod with your configuration"
echo "2. For development: docker-compose -f docker-compose.dev.yml up -d"
echo "3. For production: docker-compose -f docker-compose.prod.yml up -d"
echo ""
echo "To generate password hash for Basic Auth:"
echo "  echo \$(htpasswd -nb admin yourpassword) | sed -e s/\\\\\$/\\\\\$\\\\\$/g"

