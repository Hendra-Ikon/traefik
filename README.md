# Traefik Setup untuk Server Terpisah (192.168.4.66)

Panduan setup Traefik di server terpisah untuk proxy ke Keycloak di server lain.

## 📋 Skenario Arsitektur

```
Internet
   ↓
[Traefik Server: 192.168.4.66]
   - Port 80 (HTTP) → Redirect ke HTTPS
   - Port 443 (HTTPS) → Proxy ke Keycloak
   ↓
[Keycloak Server: <IP_KEYCLOAK_SERVER>]
   - Port 8080 (HTTP internal)
   - PostgreSQL (internal)
```

## 🚀 Langkah Setup

### 1. Di Server Keycloak (Server Saat Ini)

1. **Stop Traefik yang ada:**
   ```bash
   docker compose -f docker-compose-dev.yml stop traefik
   docker compose -f docker-compose-dev.yml rm traefik
   ```

2. **Gunakan docker-compose-keycloak-only.yml:**
   ```bash
   docker compose -f docker-compose-keycloak-only.yml up -d
   ```

3. **Pastikan port 8080 accessible dari server Traefik:**
   - Cek firewall: `sudo ufw allow from 192.168.4.66 to any port 8080`
   - Atau buka port 8080 untuk network internal

4. **Catat IP server Keycloak:**
   ```bash
   hostname -I
   # atau
   ip addr show
   ```

### 2. Di Server Traefik (192.168.4.66)

1. **Copy file ke server Traefik:**
   ```bash
   # Di server Keycloak, copy folder traefik-separate-server ke server Traefik
   scp -r traefik-separate-server/ user@192.168.4.66:/path/to/traefik/
   ```

2. **Copy certificate files:**
   ```bash
   # Copy certificate ke server Traefik
   scp traefik/certs/maipark.com.crt user@192.168.4.66:/path/to/traefik/certs/
   scp traefik/certs/maipark.com.key user@192.168.4.66:/path/to/traefik/certs/
   ```

3. **Set permission certificate:**
   ```bash
   chmod 600 /path/to/traefik/certs/maipark.com.key
   chmod 644 /path/to/traefik/certs/maipark.com.crt
   ```

4. **Edit konfigurasi Keycloak:**
   ```bash
   # Edit file dynamic/keycloak.yml
   # Ganti <KEYCLOAK_SERVER_IP> dengan IP server Keycloak
   # Contoh: "http://192.168.4.67:8080"
   nano dynamic/keycloak.yml
   ```

5. **Jalankan Traefik:**
   ```bash
   docker compose -f docker-compose-traefik.yml up -d
   ```

## 🔧 Konfigurasi

### Keycloak Server
- **File:** `docker-compose-keycloak-only.yml`
- **Port:** 8080 (exposed ke network)
- **Proxy Trust:** `KC_PROXY_TRUSTED_ADDRESSES: "192.168.4.66"`

### Traefik Server (192.168.4.66)
- **File:** `docker-compose-traefik.yml`
- **Port:** 80 (HTTP), 443 (HTTPS)
- **Keycloak URL:** `http://<KEYCLOAK_SERVER_IP>:8080`

## 🔒 Firewall Configuration

### Di Server Keycloak:
```bash
# Allow Traefik server untuk akses port 8080
sudo ufw allow from 192.168.4.66 to any port 8080
```

### Di Server Traefik:
```bash
# Allow HTTP dan HTTPS
sudo ufw allow 80/tcp
sudo ufw allow 443/tcp
```

## ✅ Testing

1. **Test koneksi dari Traefik ke Keycloak:**
   ```bash
   # Di server Traefik
   curl http://<KEYCLOAK_SERVER_IP>:8080/health/ready
   ```

2. **Test akses via domain:**
   ```bash
   curl -k https://auth.maipark.com
   ```

3. **Cek Traefik dashboard:**
   ```bash
   # Akses http://192.168.4.66:8080
   ```

## 📝 Catatan Penting

1. **IP Address:** Pastikan IP server Keycloak tidak berubah atau gunakan hostname yang resolve ke IP
2. **Network:** Pastikan kedua server bisa saling akses (ping test)
3. **Certificate:** Pastikan certificate file ada di server Traefik
4. **Firewall:** Pastikan firewall allow koneksi antara kedua server

## 🔄 Rollback

Jika ingin kembali ke setup sebelumnya (Traefik di server yang sama):

```bash
# Di server Keycloak
docker compose -f docker-compose-keycloak-only.yml down
docker compose -f docker-compose-dev.yml up -d
```

