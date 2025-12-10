# Testing Traefik di Localhost

Panduan untuk testing Traefik di localhost tanpa SSL certificate.

## Quick Start

```bash
# 1. Pastikan network sudah dibuat
docker network create traefik-public

# 2. Buat file .env.dev (jika belum ada)
cp .env.dev.example .env.dev

# 3. Edit .env.dev - minimal set ACME_EMAIL (bisa dummy untuk localhost)
echo "ACME_EMAIL=test@localhost" >> .env.dev

# 4. Jalankan Traefik untuk development
docker-compose -f docker-compose.dev.yml up -d

# 5. Cek logs
docker logs traefik-dev -f
```

## Akses Dashboard

Setelah Traefik berjalan, dashboard bisa diakses di:
- **http://localhost:8080** (langsung via port)
- **http://traefik.localhost** (via HTTP entrypoint)

## Testing Services di Localhost

### ⚠️ Catatan Penting

Untuk localhost testing:
- **Gunakan entrypoint `http`** (bukan `https`)
- **Jangan gunakan `tls` atau `certResolver`** (tidak perlu SSL di localhost)
- Certificate resolver sudah dinonaktifkan di `traefik.dev.yml` untuk menghindari error ACME challenge

### 1. Testing dengan Dynamic Configuration

File di folder `dynamic/` akan otomatis di-load. Untuk testing di localhost, edit file tersebut:

**Contoh untuk Keycloak:**
Edit `dynamic/keycloak.yml` dan tambahkan router untuk localhost:

```yaml
keycloak-localhost:
  rule: "Host(`auth.localhost`)"
  entryPoints:
    - http  # Gunakan http untuk localhost
  service: keycloak-service
  middlewares:
    - keycloak-headers
  # JANGAN gunakan tls atau certResolver untuk localhost
```

### 2. Testing dengan Docker Labels

Untuk service yang di-deploy via Docker Compose, gunakan label berikut:

```yaml
labels:
  - "traefik.enable=true"
  - "traefik.docker.network=traefik-public"
  - "traefik.http.routers.myapp.rule=Host(`myapp.localhost`)"
  - "traefik.http.routers.myapp.entrypoints=http"  # Gunakan http untuk localhost
  - "traefik.http.services.myapp.loadbalancer.server.port=8080"
  # JANGAN tambahkan tls atau certResolver untuk localhost
```

**Contoh lengkap untuk Keycloak di localhost:**
```yaml
labels:
  - "traefik.enable=true"
  - "traefik.docker.network=traefik-public"
  - "traefik.http.routers.keycloak.rule=Host(`auth.localhost`)"
  - "traefik.http.routers.keycloak.entrypoints=http"
  - "traefik.http.services.keycloak.loadbalancer.server.port=8080"
```

## Konfigurasi Localhost

### Entry Points untuk Localhost

Di `docker-compose.dev.yml`, redirect HTTP ke HTTPS sudah dinonaktifkan via command line:
- HTTP (port 80) - tidak redirect ke HTTPS
- HTTPS (port 443) - tersedia tapi tidak wajib untuk localhost

### Domain Localhost

Gunakan domain `.localhost` untuk testing:
- `traefik.localhost` - Dashboard Traefik
- `auth.localhost` - Keycloak
- `api.localhost` - .NET Core API
- `odoo.localhost` - Odoo

**Catatan:** Domain `.localhost` otomatis resolve ke `127.0.0.1` di semua OS modern.

## Troubleshooting

### Error ACME Challenge di Dashboard

Jika melihat error pada router `acme-http@internal`:
- **Penyebab:** Traefik mencoba melakukan Let's Encrypt challenge
- **Solusi:** Certificate resolver sudah dinonaktifkan di `traefik.dev.yml`
- **Restart Traefik:**
  ```bash
  docker-compose -f docker-compose.dev.yml restart
  ```
- Error ini tidak mempengaruhi fungsi Traefik untuk localhost testing

### Dashboard tidak bisa diakses

1. Cek container berjalan:
   ```bash
   docker ps | grep traefik
   ```

2. Cek logs:
   ```bash
   docker logs traefik-dev
   ```

3. Cek port 8080 tidak digunakan aplikasi lain:
   ```bash
   lsof -i :8080
   ```

### Service tidak bisa diakses

1. Pastikan service menggunakan network `traefik-public`:
   ```bash
   docker network inspect traefik-public
   ```

2. Pastikan label `traefik.enable=true` ada di service

3. Pastikan entrypoint menggunakan `http` bukan `https` untuk localhost

### Error "network traefik-public not found"

```bash
docker network create traefik-public
```

## Contoh Testing Service

### Test dengan curl

```bash
# Test dashboard
curl http://localhost:8080

# Test service (contoh: auth.localhost)
curl http://auth.localhost
```

### Test dengan browser

Tambahkan di `/etc/hosts` (Linux/Mac) atau `C:\Windows\System32\drivers\etc\hosts` (Windows):
```
127.0.0.1 traefik.localhost
127.0.0.1 auth.localhost
127.0.0.1 api.localhost
127.0.0.1 odoo.localhost
```

Atau gunakan domain `.localhost` yang otomatis resolve.

## Next Steps

Setelah testing di localhost berhasil, untuk production:
1. Gunakan `docker-compose.prod.yml`
2. Set domain yang benar di `.env.prod`
3. Pastikan DNS sudah di-set
4. Traefik akan otomatis generate SSL certificate via Let's Encrypt

