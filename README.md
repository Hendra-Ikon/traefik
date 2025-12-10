# Traefik Configuration untuk Keycloak

Konfigurasi Traefik untuk Keycloak dengan dukungan environment production dan development.

## Struktur Direktori

```
traefik/
├── traefik.yml              # Konfigurasi utama Traefik (production)
├── traefik.dev.yml          # Konfigurasi Traefik untuk development
├── docker-compose.dev.yml   # Docker Compose untuk development
├── docker-compose.prod.yml  # Docker Compose untuk production
├── setup.sh                 # Script untuk setup otomatis
├── generate-selfsigned-cert.sh  # Script untuk generate self-signed certificate
├── certs/                   # Folder untuk certificates
│   ├── maipark.com.crt      # Wildcard certificate *.maipark.com
│   └── maipark.com.key      # Private key
├── acme/                    # Folder untuk Let's Encrypt certificates
│   └── acme.json
├── dynamic/                 # Konfigurasi dinamis
│   └── keycloak.yml        # Konfigurasi Keycloak
└── examples/                # Contoh docker-compose
    └── keycloak-docker-compose.yml
```

## Quick Start

### 1. Setup Awal

```bash
# Jalankan setup script
./setup.sh

# Edit environment files
nano .env.dev    # untuk development
nano .env.prod   # untuk production
```

### 2. Development Setup

```bash
# Copy contoh environment file
cp .env.dev.example .env.dev

# Edit .env.dev sesuai kebutuhan
nano .env.dev

# Jalankan Traefik untuk development
docker-compose -f docker-compose.dev.yml up -d
```

**Akses Dashboard Development:**
- HTTP: http://localhost:8080
- atau: http://traefik.localhost

**Akses Keycloak Development:**
- http://keycloak.localhost
- http://auth.localhost

### 3. Production Setup

```bash
# Copy contoh environment file
cp .env.prod.example .env.prod

# Edit .env.prod dengan domain dan email yang benar
nano .env.prod

# Jalankan Traefik untuk production
docker-compose -f docker-compose.prod.yml up -d
```

**Akses Dashboard Production:**
- HTTPS: https://traefik.yourdomain.com
- (dengan Basic Auth)

**Akses Keycloak Production:**
- https://auth.maipark.com

## Konfigurasi Keycloak

### Service Configuration

Keycloak service dikonfigurasi di `dynamic/keycloak.yml`:
- **URL:** `http://192.168.4.67:8080/`
- **Domain Development:** `keycloak.localhost`, `auth.localhost`
- **Domain Production:** `auth.maipark.com`

### Router Configuration

**Development:**
- EntryPoint: `http` (tidak perlu SSL)
- Domain: `keycloak.localhost` atau `auth.localhost`

**Production:**
- EntryPoint: `https` (dengan wildcard certificate)
- Domain: `auth.maipark.com`

## Certificates

### Wildcard Certificate

Certificate wildcard `*.maipark.com` sudah dikonfigurasi:
- **Certificate:** `certs/maipark.com.crt`
- **Private Key:** `certs/maipark.com.key`

Certificate ini akan otomatis digunakan untuk semua subdomain `*.maipark.com`.

### Let's Encrypt (Alternatif)

Jika ingin menggunakan Let's Encrypt:
1. Set `ACME_EMAIL` di `.env.prod`
2. Uncomment `certResolver: letsencrypt` di `dynamic/keycloak.yml`

Lihat **[CERTIFICATE_SETUP.md](CERTIFICATE_SETUP.md)** untuk detail lengkap.

## Dokumentasi

- **[KEYCLOAK_SETUP.md](KEYCLOAK_SETUP.md)** - Panduan lengkap setup Keycloak
- **[CERTIFICATE_SETUP.md](CERTIFICATE_SETUP.md)** - Setup certificate
- **[TESTING_LOCALHOST.md](TESTING_LOCALHOST.md)** - Testing di localhost

## Troubleshooting

### Keycloak tidak bisa diakses

1. **Cek Keycloak server:**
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

### Certificate tidak ter-load

1. **Cek file ada:**
   ```bash
   ls -lh certs/maipark.com.*
   ```

2. **Cek permission:**
   ```bash
   chmod 600 certs/maipark.com.key
   ```

### Network tidak ditemukan

```bash
docker network create traefik-public
```

## Catatan Penting

1. **Security**: Jangan commit file `.env.prod` dan `acme/acme.json` ke repository
2. **Backup**: Backup `acme/acme.json` secara berkala
3. **Ports**: Pastikan port 80 dan 443 tidak digunakan aplikasi lain
4. **Network**: Keycloak service harus bisa diakses dari network `traefik-public`
5. **Keycloak Config**: Pastikan Keycloak dikonfigurasi dengan `KC_PROXY=edge`
