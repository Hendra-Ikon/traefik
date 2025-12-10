# Setup Traefik dan Keycloak di Server Berbeda

Konfigurasi untuk setup dimana Traefik dan Keycloak berada di server yang berbeda.

## 🖥️ Server Configuration

- **Traefik Server:** `192.168.4.66:8080` (Dashboard Traefik)
- **Keycloak Server:** `192.168.4.67:8080` (Keycloak Service)

## ✅ Konfigurasi

### 1. Traefik Configuration (`dynamic/keycloak.yml`)

Service Keycloak sudah dikonfigurasi untuk mengakses server eksternal:

```yaml
services:
  keycloak-service:
    loadBalancer:
      servers:
        - url: "http://192.168.4.67:8080"
```

### 2. Network Configuration

Karena Keycloak di server berbeda, **tidak perlu** network `traefik-public` untuk Keycloak. Traefik akan mengakses Keycloak via HTTP langsung ke IP `192.168.4.67:8080`.

### 3. Firewall & Network Access

Pastikan Traefik server (`192.168.4.66`) bisa mengakses Keycloak server (`192.168.4.67`):

```bash
# Di Traefik server (192.168.4.66), test koneksi ke Keycloak
curl http://192.168.4.67:8080/health/ready

# Pastikan firewall tidak memblokir
# Di Keycloak server (192.168.4.67), allow port 8080 dari Traefik server
sudo ufw allow from 192.168.4.66 to any port 8080
```

## 🚀 Deployment

### Step 1: Deploy Traefik di Server 192.168.4.66

```bash
# Di server 192.168.4.66
cd /path/to/traefik
docker-compose -f docker-compose.prod.yml up -d

# Verifikasi Traefik running
curl http://localhost:8080
```

### Step 2: Deploy Certificate (jika perlu)

```bash
# Copy certificate ke Traefik server
scp certs/maipark.com.* user@192.168.4.66:/path/to/traefik/certs/

# Atau gunakan script
./deploy-certificates.sh user@192.168.4.66:/path/to/traefik/certs
```

### Step 3: Verifikasi Keycloak Accessible

```bash
# Di Traefik server (192.168.4.66), test akses ke Keycloak
curl http://192.168.4.67:8080/health/ready

# Harus return: {"status":"UP"}
```

### Step 4: Restart Traefik

```bash
# Di Traefik server
docker-compose -f docker-compose.prod.yml restart

# Cek logs
docker logs traefik-prod -f
```

## 🔧 Keycloak Server Configuration

Di server Keycloak (`192.168.4.67`), pastikan:

### 1. Keycloak Environment Variables

```bash
# Untuk development
KC_PROXY=edge
KC_HOSTNAME_STRICT=false
KC_HTTP_ENABLED=true
KC_HOSTNAME=keycloak.localhost
KC_HOSTNAME_PORT=80

# Untuk production
KC_PROXY=edge
KC_HOSTNAME_STRICT=false
KC_HTTP_ENABLED=true
KC_HOSTNAME=auth.maipark.com
KC_HOSTNAME_PORT=443
```

### 2. Port 8080 Terbuka

```bash
# Pastikan port 8080 accessible dari Traefik server
sudo ufw allow from 192.168.4.66 to any port 8080

# Atau allow dari semua (tidak disarankan untuk production)
sudo ufw allow 8080/tcp
```

### 3. Health Check Endpoint

Pastikan Keycloak health check endpoint accessible:
```bash
curl http://192.168.4.67:8080/health/ready
```

## 📋 Router Configuration

### Development

Router untuk development sudah dikonfigurasi:
- **Domain:** `keycloak.localhost`, `auth.localhost`
- **EntryPoint:** `http`
- **Service:** `http://192.168.4.67:8080`

### Production

Router untuk production:
- **Domain:** `auth.maipark.com`
- **EntryPoint:** `https`
- **Service:** `http://192.168.4.67:8080`
- **Certificate:** Wildcard `*.maipark.com`

## 🆘 Troubleshooting

### Traefik tidak bisa akses Keycloak

1. **Test koneksi dari Traefik server:**
   ```bash
   # Di server 192.168.4.66
   curl http://192.168.4.67:8080/health/ready
   ```

2. **Cek firewall:**
   ```bash
   # Di Keycloak server (192.168.4.67)
   sudo ufw status
   sudo ufw allow from 192.168.4.66 to any port 8080
   ```

3. **Cek Keycloak running:**
   ```bash
   # Di Keycloak server
   docker ps | grep keycloak
   curl http://localhost:8080/health/ready
   ```

### Error "Connection refused" atau "Timeout"

1. **Cek network connectivity:**
   ```bash
   # Di Traefik server
   ping 192.168.4.67
   telnet 192.168.4.67 8080
   ```

2. **Cek Keycloak binding:**
   - Pastikan Keycloak bind ke `0.0.0.0:8080` bukan `127.0.0.1:8080`
   - Check Keycloak config: `KC_HTTP_ENABLED=true`

3. **Cek firewall di kedua server:**
   ```bash
   # Traefik server
   sudo ufw status
   
   # Keycloak server
   sudo ufw status
   ```

### Keycloak redirect loop

Pastikan Keycloak environment variables:
```bash
KC_PROXY=edge
KC_HOSTNAME=auth.maipark.com  # Sesuai dengan domain di Traefik router
```

## 📝 Architecture Diagram

```
┌─────────────────────┐         ┌─────────────────────┐
│  Traefik Server     │         │  Keycloak Server   │
│  192.168.4.66       │         │  192.168.4.67       │
│                     │         │                     │
│  ┌───────────────┐  │         │  ┌───────────────┐  │
│  │   Traefik     │  │────────▶│  │   Keycloak    │  │
│  │   :8080       │  │  HTTP   │  │   :8080       │  │
│  └───────────────┘  │         │  └───────────────┘  │
│                     │         │                     │
│  Ports:             │         │  Ports:             │
│  - 80 (HTTP)        │         │  - 8080 (Keycloak)  │
│  - 443 (HTTPS)      │         │                     │
│  - 8080 (Dashboard)│         │                     │
└─────────────────────┘         └─────────────────────┘
         │
         │ HTTPS
         ▼
   ┌─────────────┐
   │   Client    │
   │  Browser    │
   └─────────────┘
```

## ✅ Checklist

- [ ] Traefik running di `192.168.4.66`
- [ ] Keycloak running di `192.168.4.67:8080`
- [ ] Network connectivity: Traefik bisa akses Keycloak
- [ ] Firewall configured: Port 8080 accessible dari Traefik server
- [ ] Certificate deployed ke Traefik server
- [ ] Keycloak environment variables configured
- [ ] DNS configured (untuk production)
- [ ] Health check working: `curl http://192.168.4.67:8080/health/ready`

