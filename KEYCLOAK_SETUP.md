# Setup Keycloak dengan Traefik (Development Branch)

Konfigurasi Traefik untuk Keycloak di server terpisah:
- **Traefik Server:** `192.168.4.66:8080` (Dashboard)
- **Keycloak Server:** `192.168.4.67:8080` (Service)

## ✅ Konfigurasi

### Keycloak Service URL
- **URL:** `http://192.168.4.67:8080/`
- **Konfigurasi:** `dynamic/keycloak.yml`

### Domain yang Didukung

**Development:**
- `keycloak.localhost` (via HTTP)
- `auth.localhost` (via HTTP)
- `auth-dev.maipark.com` (via HTTP)

**Production:**
- `auth.maipark.com` (via HTTPS dengan wildcard certificate)

## 🚀 Cara Menggunakan

### 1. Development (Localhost)

```bash
# Jalankan Traefik
docker-compose -f docker-compose.dev.yml up -d

# Akses Keycloak
# http://keycloak.localhost
# atau
# http://auth.localhost
```

### 2. Production

```bash
# Jalankan Traefik
docker-compose -f docker-compose.prod.yml up -d

# Akses Keycloak
# https://auth.maipark.com
```

## 📋 File Konfigurasi

### `dynamic/keycloak.yml`

Router untuk development dan production sudah dikonfigurasi:
- **Development:** Menggunakan entryPoint `http` (tidak perlu SSL)
- **Production:** Menggunakan entryPoint `https` dengan wildcard certificate

### Service Configuration

```yaml
keycloak-service:
  loadBalancer:
    servers:
      - url: "http://192.168.4.67:8080"
```

## 🔧 Keycloak Configuration

Pastikan Keycloak dikonfigurasi dengan benar:

### Environment Variables untuk Keycloak

```bash
KC_PROXY=edge
KC_HOSTNAME_STRICT=false
KC_HTTP_ENABLED=true
```

### Untuk Development:
```bash
KC_HOSTNAME=keycloak.localhost
KC_HOSTNAME_PORT=80
```

### Untuk Production:
```bash
KC_HOSTNAME=auth.maipark.com
KC_HOSTNAME_PORT=443
```

## 🆘 Troubleshooting

### Keycloak tidak bisa diakses

1. **Cek Keycloak server running:**
   ```bash
   curl http://192.168.4.67:8080/health/ready
   ```

2. **Cek Traefik logs:**
   ```bash
   docker logs traefik-dev -f
   ```

3. **Cek router di dashboard:**
   - Buka http://localhost:8080
   - Lihat tab "Routers"
   - Cek router `keycloak-dev` status

### Error "X-Forwarded-Proto" atau "X-Forwarded-Host"

Pastikan Keycloak environment variable:
```bash
KC_PROXY=edge
```

### Domain tidak resolve

**Development:**
- Gunakan `keycloak.localhost` atau `auth.localhost`
- Domain `.localhost` otomatis resolve ke `127.0.0.1`

**Production:**
- Pastikan DNS sudah di-set untuk `auth.maipark.com`

## 📝 Catatan

- File konfigurasi Odoo dan .NET Core sudah dihapus
- Hanya Keycloak yang dikonfigurasi
- Development menggunakan HTTP (tidak perlu SSL)
- Production menggunakan HTTPS dengan wildcard certificate `*.maipark.com`

