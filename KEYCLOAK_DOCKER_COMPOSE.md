# Docker Compose Keycloak dengan Traefik

Docker Compose file untuk Keycloak yang sudah terintegrasi dengan Traefik.

## ✅ Perubahan dari File Original

### 1. Network Configuration
- ✅ Menambahkan network `traefik-public` (external)
- ✅ Keycloak dan Postgres menggunakan `traefik-public` network

### 2. Port Mapping
- ❌ **Dihapus** `ports: - "8080:8080"` karena akan di-handle oleh Traefik
- Keycloak hanya bisa diakses melalui Traefik

### 3. Environment Variables untuk Proxy
- ✅ `KC_PROXY=edge` - Penting untuk reverse proxy
- ✅ `KC_HOSTNAME_STRICT=false` - Fleksibel untuk development
- ✅ `KC_HTTP_ENABLED=true` - Enable HTTP
- ✅ `KC_HOSTNAME=keycloak.localhost` - Domain development
- ✅ `KC_HOSTNAME_PORT=80` - Port HTTP

### 4. Traefik Labels
- ✅ Router untuk development: `keycloak.localhost` dan `auth.localhost`
- ✅ EntryPoint: `http` (untuk development)
- ✅ Middlewares: headers dan compression
- ✅ Service port: `8080`

## 🚀 Cara Menggunakan

### 1. Pastikan Traefik Berjalan

```bash
# Jalankan Traefik terlebih dahulu
docker-compose -f docker-compose.dev.yml up -d
```

### 2. Jalankan Keycloak

```bash
# Di folder yang berisi docker-compose Keycloak
docker-compose up -d
```

### 3. Akses Keycloak

- **Via Traefik:** http://keycloak.localhost
- **Atau:** http://auth.localhost

**Tidak bisa diakses langsung** di `http://localhost:8080` karena port tidak di-expose.

## 📋 Konfigurasi

### Development (Current)

File `examples/keycloak-docker-compose.yml` dikonfigurasi untuk development:
- Domain: `keycloak.localhost`
- EntryPoint: `http` (tidak perlu SSL)
- Network: `traefik-public`

### Production

Untuk production, tambahkan labels berikut:

```yaml
labels:
  # Production Router
  - "traefik.http.routers.keycloak-prod.rule=Host(`auth.maipark.com`)"
  - "traefik.http.routers.keycloak-prod.entrypoints=https"
  - "traefik.http.routers.keycloak-prod.tls=true"
  - "traefik.http.routers.keycloak-prod.service=keycloak-service"
  - "traefik.http.routers.keycloak-prod.middlewares=keycloak-headers,keycloak-compress"
```

Dan update environment variables:
```yaml
KC_HOSTNAME: "auth.maipark.com"
KC_HOSTNAME_PORT: 443
```

## 🔧 Environment Variables Penting

### Untuk Development
```yaml
KC_PROXY: edge
KC_HOSTNAME_STRICT: "false"
KC_HTTP_ENABLED: "true"
KC_HOSTNAME: "keycloak.localhost"
KC_HOSTNAME_PORT: 80
```

### Untuk Production
```yaml
KC_PROXY: edge
KC_HOSTNAME_STRICT: "false"
KC_HTTP_ENABLED: "true"
KC_HOSTNAME: "auth.maipark.com"
KC_HOSTNAME_PORT: 443
```

## 🆘 Troubleshooting

### Keycloak tidak bisa diakses

1. **Cek container running:**
   ```bash
   docker ps | grep keycloak
   ```

2. **Cek network:**
   ```bash
   docker network inspect traefik-public | grep keycloak
   ```

3. **Cek Traefik router:**
   - Buka http://localhost:8080 (Traefik dashboard)
   - Lihat tab "Routers"
   - Cek router `keycloak-dev` status

4. **Cek logs:**
   ```bash
   docker logs keycloak-dev
   docker logs traefik-dev
   ```

### Error "X-Forwarded-Proto" atau "X-Forwarded-Host"

Pastikan environment variable:
```yaml
KC_PROXY: edge
```

### Keycloak redirect loop

Pastikan:
- `KC_HOSTNAME` sesuai dengan domain di Traefik router
- `KC_PROXY=edge` sudah di-set
- Headers `X-Forwarded-Proto` dan `X-Forwarded-Host` sudah dikonfigurasi di Traefik

## 📝 Catatan

- Keycloak **tidak bisa diakses langsung** di port 8080
- Semua akses harus melalui Traefik
- Untuk development, gunakan `keycloak.localhost` atau `auth.localhost`
- Untuk production, gunakan `auth.maipark.com` dengan HTTPS

