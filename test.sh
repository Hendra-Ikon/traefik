#!/bin/bash
# Script untuk test koneksi dari Traefik server ke Keycloak server
# Jalankan di server Traefik (192.168.4.66)

echo "=========================================="
echo "Testing Connection to Keycloak Server"
echo "From: Traefik Server (192.168.4.66)"
echo "To: Keycloak Server (192.168.4.67:8080)"
echo "=========================================="
echo ""

# 1. Test ping
echo "1. Testing Ping..."
if ping -c 3 192.168.4.67 > /dev/null 2>&1; then
    echo "   ✓ Ping successful"
else
    echo "   ✗ Ping failed - check network connectivity"
    exit 1
fi
echo ""

# 2. Test port connectivity
echo "2. Testing Port 8080..."
if timeout 3 bash -c "cat < /dev/null > /dev/tcp/192.168.4.67/8080" 2>/dev/null; then
    echo "   ✓ Port 8080 is open"
else
    echo "   ✗ Port 8080 is closed or unreachable"
    echo "   → Check firewall on Keycloak server:"
    echo "     sudo ufw allow from 192.168.4.66 to any port 8080"
    exit 1
fi
echo ""

# 3. Test HTTP connection
echo "3. Testing HTTP Connection..."
HTTP_RESPONSE=$(curl -s -o /dev/null -w "%{http_code}" --connect-timeout 5 http://192.168.4.67:8080/ 2>/dev/null)
if [ "$HTTP_RESPONSE" = "200" ] || [ "$HTTP_RESPONSE" = "302" ] || [ "$HTTP_RESPONSE" = "404" ]; then
    echo "   ✓ HTTP connection successful (Status: $HTTP_RESPONSE)"
else
    echo "   ✗ HTTP connection failed (Status: $HTTP_RESPONSE)"
    echo "   → Check if Keycloak is running:"
    echo "     docker ps | grep keycloak"
    exit 1
fi
echo ""

# 4. Test health endpoint
echo "4. Testing Health Endpoint..."
HEALTH_RESPONSE=$(curl -s -o /dev/null -w "%{http_code}" --connect-timeout 5 http://192.168.4.67:8080/health/ready 2>/dev/null)
if [ "$HEALTH_RESPONSE" = "200" ]; then
    echo "   ✓ Health check successful (Status: $HEALTH_RESPONSE)"
    curl -s http://192.168.4.67:8080/health/ready | head -3
elif [ "$HEALTH_RESPONSE" = "404" ]; then
    echo "   ⚠ Health endpoint not found (Status: 404)"
    echo "   → Trying alternative endpoints..."
    curl -s http://192.168.4.67:8080/health 2>/dev/null | head -3 || echo "   → /health also not found"
else
    echo "   ✗ Health check failed (Status: $HEALTH_RESPONSE)"
fi
echo ""

# 5. Test from Traefik container
echo "5. Testing from Traefik Container..."
if docker exec traefik curl -s -o /dev/null -w "%{http_code}" --connect-timeout 5 http://192.168.4.67:8080/ 2>/dev/null; then
    echo "   ✓ Connection from Traefik container successful"
else
    echo "   ✗ Connection from Traefik container failed"
    echo "   → Check Traefik container network configuration"
fi
echo ""

# 6. Test DNS resolution (if applicable)
echo "6. Testing DNS Resolution..."
if getent hosts auth.maipark.com > /dev/null 2>&1; then
    echo "   ✓ DNS resolution for auth.maipark.com successful"
    getent hosts auth.maipark.com
else
    echo "   ⚠ DNS resolution not configured (this is OK if using IP directly)"
fi
echo ""

echo "=========================================="
echo "Test Complete!"
echo "=========================================="

