# Deployment Guide: Traefik & Keycloak

Panduan lengkap step-by-step untuk deploy Traefik dan setup Keycloak di server terpisah.

## 🖥️ Server Configuration

- **Traefik Server:** `192.168.4.66:8080`
- **Keycloak Server:** `192.168.4.67:8080`

---

## 📦 PART 1: Setup Traefik Server (192.168.4.66)

### Step 1: Persiapan Server

```bash
# Login ke server Traefik
ssh user@192.168.4.66

# Update system (opsional)
sudo apt update && sudo apt upgrade -y

# Install Docker & Docker Compose (jika belum ada)
curl -fsSL https://get.docker.com -o get-docker.sh
sudo sh get-docker.sh
sudo usermod -aG docker $USER

# Install Docker Compose
sudo curl -L "https://github.com/docker/compose/releases/latest/download/docker-compose-$(uname -s)-$(uname -m)" -o /usr/local/bin/docker-compose
sudo chmod +x /usr/local/bin/docker-compose

# Logout dan login lagi untuk apply group docker
exit
ssh user@192.168.4.66
```

### Step 2: Clone/Pull Repository

```bash
# Clone repository atau pull dari branch dev
cd /opt  # atau folder yang diinginkan
git clone <repository-url> traefik
cd traefik/traefik

# Atau jika sudah ada, pull latest
git pull origin dev
```

### Step 3: Setup Network

```bash
# Buat Docker network untuk Traefik
docker network create traefik-public

# Verifikasi network
docker network ls | grep traefik-public
```

### Step 4: Setup Environment Files

```bash
# Copy contoh environment file
cp .env.dev.example .env.dev
cp .env.prod.example .env.prod

# Edit environment file untuk production
nano .env.prod
```

**Isi `.env.prod`:**
```bash
# Domain Configuration
DOMAIN=maipark.com
TRAEFIK_SUBDOMAIN=traefik

# Traefik Dashboard
TRAEFIK_DASHBOARD_INSECURE=false
TRAEFIK_DEBUG=false
LOG_LEVEL=INFO

# Let's Encrypt Configuration (opsional, jika pakai Let's Encrypt)
ACME_EMAIL=admin@maipark.com

# Basic Auth untuk Traefik Dashboard
# Generate password: echo $(htpasswd -nb admin yourpassword) | sed -e s/\\$/\\$\\$/g
TRAEFIK_USERNAME=admin
TRAEFIK_HASHED_PASSWORD=$2y$10$...your-hashed-password-here...
```

### Step 5: Deploy Certificates

```bash
# Buat folder certs jika belum ada
mkdir -p certs acme dynamic
chmod 600 acme/acme.json

# Copy certificate dari local (jika ada)
# Dari local machine:
scp certs/maipark.com.crt user@192.168.4.66:/opt/traefik/traefik/certs/
scp certs/maipark.com.key user@192.168.4.66:/opt/traefik/traefik/certs/

# Set permissions di server
chmod 644 certs/maipark.com.crt
chmod 600 certs/maipark.com.key
```

### Step 6: Verifikasi Konfigurasi

```bash
# Cek file konfigurasi
ls -la traefik.yml
ls -la dynamic/keycloak.yml
ls -la certs/maipark.com.*

# Cek konfigurasi Keycloak service URL
grep "192.168.4.67" dynamic/keycloak.yml
```

### Step 7: Test Koneksi ke Keycloak

```bash
# Test apakah Traefik server bisa akses Keycloak
curl http://192.168.4.67:8080/health/ready

# Harus return: {"status":"UP"} atau similar
# Jika error, cek firewall dan network connectivity
```

### Step 8: Deploy Traefik

```bash
# Jalankan Traefik untuk production
docker-compose -f docker-compose.prod.yml up -d

# Cek status
docker ps | grep traefik

# Cek logs
docker logs traefik-prod -f
```

### Step 9: Verifikasi Traefik

```bash
# Test Traefik dashboard
curl http://localhost:8080

# Test router Keycloak (jika DNS sudah di-set)
curl -H "Host: auth.maipark.com" http://localhost

# Atau via browser
# http://192.168.4.66:8080 (Dashboard Traefik)
```

### Step 10: Setup Firewall (jika perlu)

```bash
# Allow port 80, 443, dan 8080
sudo ufw allow 80/tcp
sudo ufw allow 443/tcp
sudo ufw allow 8080/tcp

# Atau allow dari IP tertentu
sudo ufw allow from <your-ip> to any port 8080
```

---

## 🔐 PART 2: Setup Keycloak Server (192.168.4.67)

### Step 1: Persiapan Server

```bash
# Login ke server Keycloak
ssh user@192.168.4.67

# Install Docker & Docker Compose (jika belum ada)
# Sama seperti Step 1 di Traefik server
```

### Step 2: Setup Keycloak dengan Docker Compose

```bash
# Buat folder untuk Keycloak
mkdir -p /opt/keycloak
cd /opt/keycloak

# Buat docker-compose.yml (gunakan contoh dari examples/keycloak-docker-compose.yml)
# Atau copy dari repository
```

**File `docker-compose.yml` untuk Keycloak:**

```yaml
version: "3.8"

services:
  postgres:
    image: postgres:15
    restart: always
    container_name: postgres
    environment:
      POSTGRES_DB: keycloak
      POSTGRES_USER: keycloak
      POSTGRES_PASSWORD: keycloak
    ports: 
      - "5432:5432"
    volumes:
      - postgres_data:/var/lib/postgresql/data
    networks:
      - keycloak-network

  keycloak:
    build: .  # Atau gunakan image: quay.io/keycloak/keycloak:latest
    restart: always
    container_name: keycloak-dev
    command: ["start-dev"]
    environment:
      # Database Configuration
      KC_DB: postgres
      KC_DB_USERNAME: keycloak
      KC_DB_PASSWORD: keycloak
      KC_DB_URL_HOST: postgres
      KC_DB_URL_DATABASE: keycloak
      KC_DB_URL_PORT: 5432

      # Admin Configuration
      KC_BOOTSTRAP_ADMIN_USERNAME: "admin"
      KC_BOOTSTRAP_ADMIN_PASSWORD: "admin"

      # Logging & Monitoring
      KC_LOG_LEVEL: DEBUG
      KC_HEALTH_ENABLED: "true"
      KC_METRICS_ENABLED: "true"

      # ⚠️ PENTING: Proxy Configuration untuk Traefik
      KC_PROXY: edge
      KC_HOSTNAME_STRICT: "false"
      KC_HOSTNAME_STRICT_HTTPS: "false"
      KC_HTTP_ENABLED: "true"
      
      # Development Configuration
      KC_HOSTNAME: "keycloak.localhost"
      KC_HOSTNAME_PORT: 80
      KC_HOSTNAME_STRICT_BACKCHANNEL: "false"

    # Expose port untuk Traefik akses
    ports:
      - "0.0.0.0:8080:8080"  # Bind ke semua interface, bukan hanya localhost
    
    depends_on:
      - postgres
    networks:
      - keycloak-network
    volumes:
      - ./themes:/opt/keycloak/themes

volumes:
  postgres_data:

networks:
  keycloak-network:
    driver: bridge
```

### Step 3: Environment Variables untuk Production

Jika untuk production, update environment variables:

```yaml
environment:
  # ... (database config sama)
  
  # Production Configuration
  KC_PROXY: edge
  KC_HOSTNAME_STRICT: "false"
  KC_HTTP_ENABLED: "true"
  KC_HOSTNAME: "auth.maipark.com"
  KC_HOSTNAME_PORT: 443
  KC_HOSTNAME_STRICT_BACKCHANNEL: "false"
```

### Step 4: Deploy Keycloak

```bash
# Jalankan Keycloak
docker-compose up -d

# Cek status
docker ps | grep keycloak

# Cek logs
docker logs keycloak-dev -f
```

### Step 5: Verifikasi Keycloak

```bash
# Test health check
curl http://localhost:8080/health/ready

# Test dari Traefik server
# Di server 192.168.4.66:
curl http://192.168.4.67:8080/health/ready

# Harus return: {"status":"UP"}
```

### Step 6: Setup Firewall

```bash
# Allow port 8080 dari Traefik server
sudo ufw allow from 192.168.4.66 to any port 8080

# Atau allow dari semua (tidak disarankan untuk production)
# sudo ufw allow 8080/tcp

# Cek firewall status
sudo ufw status
```

### Step 7: Verifikasi Keycloak Binding

```bash
# Pastikan Keycloak bind ke 0.0.0.0, bukan 127.0.0.1
# Cek dengan:
netstat -tlnp | grep 8080
# atau
ss -tlnp | grep 8080

# Harus menunjukkan: 0.0.0.0:8080 atau :::8080
# Bukan: 127.0.0.1:8080
```

### Step 8: Test Akses dari Traefik Server

```bash
# Di Traefik server (192.168.4.66), test:
curl http://192.168.4.67:8080/health/ready

# Jika berhasil, akan return JSON dengan status
```

---

## ✅ Verifikasi Final

### Di Traefik Server (192.168.4.66):

```bash
# 1. Cek Traefik running
docker ps | grep traefik

# 2. Cek Traefik dashboard
curl http://localhost:8080

# 3. Test koneksi ke Keycloak
curl http://192.168.4.67:8080/health/ready

# 4. Test router Keycloak (jika DNS sudah di-set)
curl -H "Host: auth.maipark.com" http://localhost
```

### Di Keycloak Server (192.168.4.67):

```bash
# 1. Cek Keycloak running
docker ps | grep keycloak

# 2. Test health check
curl http://localhost:8080/health/ready

# 3. Test dari Traefik server
# (dari server 192.168.4.66)
curl http://192.168.4.67:8080/health/ready
```

### Via Browser:

1. **Traefik Dashboard:** http://192.168.4.66:8080
2. **Keycloak (via Traefik):** 
   - Development: http://keycloak.localhost (dengan /etc/hosts)
   - Production: https://auth.maipark.com (jika DNS sudah di-set)

---

## 🆘 Troubleshooting

### Traefik tidak bisa akses Keycloak

1. **Test network connectivity:**
   ```bash
   # Di Traefik server
   ping 192.168.4.67
   telnet 192.168.4.67 8080
   ```

2. **Cek firewall di Keycloak server:**
   ```bash
   sudo ufw allow from 192.168.4.66 to any port 8080
   ```

3. **Cek Keycloak binding:**
   ```bash
   # Di Keycloak server
   netstat -tlnp | grep 8080
   # Harus: 0.0.0.0:8080, bukan 127.0.0.1:8080
   ```

### Keycloak redirect loop

Pastikan environment variables:
```bash
KC_PROXY=edge
KC_HOSTNAME=auth.maipark.com  # Sesuai dengan domain di Traefik
```

### Certificate tidak ter-load

1. **Cek file ada:**
   ```bash
   ls -lh certs/maipark.com.*
   ```

2. **Cek permission:**
   ```bash
   chmod 644 certs/maipark.com.crt
   chmod 600 certs/maipark.com.key
   ```

3. **Restart Traefik:**
   ```bash
   docker-compose -f docker-compose.prod.yml restart
   ```

---

## 📝 Checklist Deployment

### Traefik Server (192.168.4.66)
- [ ] Docker & Docker Compose installed
- [ ] Repository cloned/pulled
- [ ] Network `traefik-public` created
- [ ] Environment file `.env.prod` configured
- [ ] Certificates deployed (`certs/maipark.com.*`)
- [ ] Traefik running (`docker ps`)
- [ ] Can access Keycloak (`curl http://192.168.4.67:8080/health/ready`)
- [ ] Traefik dashboard accessible
- [ ] Firewall configured (ports 80, 443, 8080)

### Keycloak Server (192.168.4.67)
- [ ] Docker & Docker Compose installed
- [ ] Keycloak docker-compose.yml configured
- [ ] Environment variables set (`KC_PROXY=edge`, dll)
- [ ] Keycloak running (`docker ps`)
- [ ] Health check working (`curl http://localhost:8080/health/ready`)
- [ ] Port 8080 accessible from Traefik server
- [ ] Firewall configured (allow from 192.168.4.66)
- [ ] Keycloak binding to 0.0.0.0:8080 (not 127.0.0.1)

---

## 🚀 Quick Start Commands

### Traefik Server:
```bash
cd /opt/traefik/traefik
docker network create traefik-public
cp .env.prod.example .env.prod
nano .env.prod  # Edit sesuai kebutuhan
docker-compose -f docker-compose.prod.yml up -d
```

### Keycloak Server:
```bash
cd /opt/keycloak
# Buat docker-compose.yml (lihat Step 2)
docker-compose up -d
sudo ufw allow from 192.168.4.66 to any port 8080
```

---

Selesai! Traefik dan Keycloak sudah siap digunakan.

