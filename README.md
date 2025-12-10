# Traefik Configuration untuk Production dan Development

Konfigurasi Traefik yang mendukung environment production dan development dengan contoh untuk .NET Core dan Odoo.

## Struktur Direktori

```
traefik/
├── traefik.yml              # Konfigurasi utama Traefik
├── docker-compose.dev.yml   # Docker Compose untuk development
├── docker-compose.prod.yml  # Docker Compose untuk production
├── .env.dev.example         # Contoh environment variables untuk dev
├── .env.prod.example        # Contoh environment variables untuk prod
├── setup.sh                 # Script untuk setup otomatis
├── .gitignore               # Git ignore untuk file sensitif
├── certs/                   # Folder untuk manual certificates
│   └── .gitkeep
├── acme/                    # Folder untuk Let's Encrypt certificates
│   └── acme.json
├── dynamic/                 # Konfigurasi dinamis (routers, middlewares, services)
│   ├── redirects.yml        # Konfigurasi redirect domain
│   ├── dotnet-core.yml      # Konfigurasi .NET Core
│   ├── odoo.yml             # Konfigurasi Odoo
│   └── keycloak.yml         # Konfigurasi Keycloak
└── examples/                # Contoh docker-compose untuk services
    ├── dotnet-core-docker-compose.yml
    ├── odoo-docker-compose.yml
    └── keycloak-docker-compose.yml
```

## Setup

### Quick Start (Menggunakan Setup Script)

```bash
# Jalankan setup script
./setup.sh

# Edit environment files
nano .env.dev    # untuk development
nano .env.prod   # untuk production
```

### Manual Setup

#### 1. Persiapan

```bash
# Buat network Traefik
docker network create traefik-public

# Buat folder untuk certificates
mkdir -p certs acme dynamic
chmod 600 acme/acme.json
```

### 2. Development Setup

```bash
# Copy contoh environment file
cp .env.dev.example .env.dev

# Edit .env.dev sesuai kebutuhan
# PENTING: Pastikan semua variable di-set, terutama:
# - TRAEFIK_DASHBOARD_INSECURE=true (untuk dev) atau false (untuk prod)
# - TRAEFIK_DEBUG=true atau false
# - LOG_LEVEL=DEBUG atau INFO
# - ACME_EMAIL=your-email@example.com
nano .env.dev

# Jalankan Traefik untuk development
docker-compose -f docker-compose.dev.yml up -d
```

**Akses Dashboard Development:**
- HTTP: http://localhost:8080
- atau: http://traefik.localhost

### 3. Production Setup

```bash
# Copy contoh environment file
cp .env.prod.example .env.prod

# Edit .env.prod dengan domain dan email yang benar
# PENTING: Pastikan semua variable di-set:
# - TRAEFIK_DASHBOARD_INSECURE=false (untuk production)
# - TRAEFIK_DEBUG=false
# - LOG_LEVEL=INFO
# - ACME_EMAIL=your-email@yourdomain.com
# - TRAEFIK_USERNAME=admin
# - TRAEFIK_HASHED_PASSWORD=... (generate dengan htpasswd)
nano .env.prod

# Generate password hash untuk Basic Auth
echo $(htpasswd -nb admin yourpassword) | sed -e s/\\$/\\$\\$/g

# Jalankan Traefik untuk production
docker-compose -f docker-compose.prod.yml up -d
```

**Akses Dashboard Production:**
- HTTPS: https://traefik.yourdomain.com
- (dengan Basic Auth)

## Konfigurasi Services

### .NET Core Application

Edit `dynamic/dotnet-core.yml` dan sesuaikan:
- Domain: `api.yourdomain.com`
- Container name: `dotnet-api`
- Port: `5000`

**Cara 1: Menggunakan Dynamic Configuration (File-based)**
File sudah ada di `dynamic/dotnet-core.yml`. Pastikan service name di file tersebut sesuai dengan container name Anda.

**Cara 2: Menggunakan Docker Labels (Recommended)**
Lihat contoh lengkap di `examples/dotnet-core-docker-compose.yml`. Atau gunakan label berikut:

```yaml
labels:
  - "traefik.enable=true"
  - "traefik.docker.network=traefik-public"
  - "traefik.http.routers.dotnet-api-prod.rule=Host(`api.yourdomain.com`)"
  - "traefik.http.routers.dotnet-api-prod.entrypoints=https"
  - "traefik.http.routers.dotnet-api-prod.tls.certresolver=letsencrypt"
  - "traefik.http.services.dotnet-api-service.loadbalancer.server.port=5000"
```

### Odoo Application

Edit `dynamic/odoo.yml` dan sesuaikan:
- Domain: `odoo.yourdomain.com`
- Container name: `odoo`
- Port: `8069` (web), `8072` (longpolling)

**Cara 1: Menggunakan Dynamic Configuration (File-based)**
File sudah ada di `dynamic/odoo.yml`. Pastikan service name di file tersebut sesuai dengan container name Anda.

**Cara 2: Menggunakan Docker Labels (Recommended)**
Lihat contoh lengkap di `examples/odoo-docker-compose.yml`. Atau gunakan label berikut:

```yaml
labels:
  - "traefik.enable=true"
  - "traefik.docker.network=traefik-public"
  - "traefik.http.routers.odoo-prod.rule=Host(`odoo.yourdomain.com`)"
  - "traefik.http.routers.odoo-prod.entrypoints=https"
  - "traefik.http.routers.odoo-prod.tls.certresolver=letsencrypt"
      - "traefik.http.services.odoo-service.loadbalancer.server.port=8069"
      - "traefik.http.services.odoo-longpoll-service.loadbalancer.server.port=8072"
```

### Keycloak Application

Edit `dynamic/keycloak.yml` dan sesuaikan:
- Domain: `auth.maipark.com`
- Container name: `keycloak`
- Port: `8080`

**Cara 1: Menggunakan Dynamic Configuration (File-based)**
File sudah ada di `dynamic/keycloak.yml`. Pastikan service name di file tersebut sesuai dengan container name Anda.

**Cara 2: Menggunakan Docker Labels (Recommended)**
Lihat contoh lengkap di `examples/keycloak-docker-compose.yml`. Atau gunakan label berikut:

```yaml
labels:
  - "traefik.enable=true"
  - "traefik.docker.network=traefik-public"
  - "traefik.http.routers.keycloak-prod.rule=Host(`auth.maipark.com`)"
  - "traefik.http.routers.keycloak-prod.entrypoints=https"
  - "traefik.http.routers.keycloak-prod.tls.certresolver=letsencrypt"
  - "traefik.http.services.keycloak-service.loadbalancer.server.port=8080"
```

**Catatan Penting untuk Keycloak:**
- Pastikan environment variable `KC_PROXY=edge` di-set di Keycloak
- Set `KC_HOSTNAME=auth.maipark.com` untuk production
- Keycloak memerlukan header `X-Forwarded-Proto` dan `X-Forwarded-Host` yang benar

## Redirect Domain

Edit `dynamic/redirects.yml` untuk mengatur redirect domain. Contoh:
- Redirect www ke non-www
- Redirect domain lama ke domain baru

## Certificates

Lihat panduan lengkap di **[CERTIFICATES.md](CERTIFICATES.md)**

### Quick Start

**Let's Encrypt (Production - Recommended):**
1. Set `ACME_EMAIL` di `.env.prod`
2. Tambahkan label `tls.certresolver=letsencrypt` di router
3. Traefik akan otomatis generate dan renew certificate

**Self-Signed (Development):**
```bash
# Generate self-signed certificate
./generate-selfsigned-cert.sh

# Uncomment TLS config di traefik.yml
# Restart Traefik
```

**Manual Certificate:**
1. Copy certificate ke `certs/custom.crt` dan `certs/custom.key`
2. Uncomment TLS config di `traefik.yml`
3. Restart Traefik

## Environment Variables

### Development (.env.dev)
- `TRAEFIK_DASHBOARD_INSECURE=true` - Dashboard tanpa HTTPS
- `LOG_LEVEL=DEBUG` - Logging detail
- `ACME_EMAIL` - Email untuk Let's Encrypt (opsional)

### Production (.env.prod)
- `TRAEFIK_DASHBOARD_INSECURE=false` - Dashboard dengan HTTPS
- `LOG_LEVEL=INFO` - Logging normal
- `ACME_EMAIL` - Email untuk Let's Encrypt (wajib)
- `TRAEFIK_USERNAME` - Username untuk Basic Auth
- `TRAEFIK_HASHED_PASSWORD` - Password hash untuk Basic Auth

## Troubleshooting

### Certificate tidak ter-generate
- Pastikan port 80 dan 443 terbuka
- Cek email di `.env.prod` sudah benar
- Cek log: `docker logs traefik-prod`

### Service tidak bisa diakses
- Pastikan service menggunakan network `traefik-public`
- Cek label `traefik.enable=true`
- Cek rule Host di router sesuai dengan domain

### Dashboard tidak bisa diakses
- Development: http://localhost:8080
- Production: https://traefik.yourdomain.com (dengan Basic Auth)

## Contoh Integrasi

Contoh lengkap untuk integrasi .NET Core, Odoo, dan Keycloak tersedia di folder `examples/`:
- `examples/dotnet-core-docker-compose.yml` - Contoh setup .NET Core dengan Traefik
- `examples/odoo-docker-compose.yml` - Contoh setup Odoo dengan Traefik
- `examples/keycloak-docker-compose.yml` - Contoh setup Keycloak dengan Traefik

Untuk menggunakan contoh:
1. Copy file dari `examples/` ke direktori project Anda
2. Edit domain, container name, dan port sesuai kebutuhan
3. Pastikan service menggunakan network `traefik-public`
4. Jalankan dengan `docker-compose up -d`

## Catatan Penting

1. **Security**: Jangan commit file `.env.prod` dan `acme/acme.json` ke repository
2. **Backup**: Backup `acme/acme.json` secara berkala
3. **Ports**: Pastikan port 80 dan 443 tidak digunakan aplikasi lain
4. **Network**: Semua service harus dalam network `traefik-public`
5. **Domain**: Pastikan DNS sudah di-set untuk domain yang digunakan
6. **Firewall**: Pastikan port 80 dan 443 terbuka di firewall untuk Let's Encrypt

