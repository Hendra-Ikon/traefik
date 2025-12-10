# Implementasi Multiple Certificates untuk Multiple Domains

Panduan untuk mengimplementasikan certificates untuk beberapa domain (contoh: Odoo dan Keycloak).

## Skenario: Odoo dan Keycloak dengan Domain Berbeda

**Contoh:**
- Odoo: `odoo.maipark.com`
- Keycloak: `auth.maipark.com`

## Metode 1: Let's Encrypt (Recommended) - Otomatis per Domain

Let's Encrypt akan otomatis generate certificate terpisah untuk setiap domain. Ini adalah cara termudah dan terbaik.

### Setup

1. **Konfigurasi sudah ada di `traefik.yml`:**
```yaml
certificatesResolvers:
  letsencrypt:
    acme:
      email: "${ACME_EMAIL}"
      storage: "/acme/acme.json"
      httpChallenge:
        entryPoint: http
```

2. **Set email di `.env.prod`:**
```bash
ACME_EMAIL=admin@maipark.com
```

3. **Konfigurasi Odoo** - Edit `dynamic/odoo.yml` atau gunakan Docker labels:

**Via Dynamic Configuration:**
```yaml
http:
  routers:
    odoo-prod:
      rule: "Host(`odoo.maipark.com`)"
      entryPoints:
        - https
      service: odoo-service
      tls:
        certResolver: letsencrypt  # Traefik akan generate certificate untuk odoo.maipark.com
```

**Via Docker Labels:**
```yaml
labels:
  - "traefik.http.routers.odoo.rule=Host(`odoo.maipark.com`)"
  - "traefik.http.routers.odoo.entrypoints=https"
  - "traefik.http.routers.odoo.tls=true"
  - "traefik.http.routers.odoo.tls.certresolver=letsencrypt"
```

4. **Konfigurasi Keycloak** - Edit `dynamic/keycloak.yml` atau gunakan Docker labels:

**Via Dynamic Configuration:**
```yaml
http:
  routers:
    keycloak-prod:
      rule: "Host(`auth.maipark.com`)"
      entryPoints:
        - https
      service: keycloak-service
      tls:
        certResolver: letsencrypt  # Traefik akan generate certificate untuk auth.maipark.com
```

**Via Docker Labels:**
```yaml
labels:
  - "traefik.http.routers.keycloak.rule=Host(`auth.maipark.com`)"
  - "traefik.http.routers.keycloak.entrypoints=https"
  - "traefik.http.routers.keycloak.tls=true"
  - "traefik.http.routers.keycloak.tls.certresolver=letsencrypt"
```

5. **Jalankan Traefik:**
```bash
docker-compose -f docker-compose.prod.yml up -d
```

**Hasil:**
- Traefik akan otomatis generate certificate untuk `odoo.maipark.com`
- Traefik akan otomatis generate certificate untuk `auth.maipark.com`
- Semua disimpan di `acme/acme.json`
- Auto-renew setiap 60 hari

## Metode 2: Manual Certificates - Satu Certificate per Domain

Jika Anda punya certificate terpisah untuk setiap domain.

### Setup

1. **Letakkan certificates di folder `certs/`:**
```bash
certs/
├── odoo.maipark.com.crt
├── odoo.maipark.com.key
├── auth.maipark.com.crt
└── auth.maipark.com.key
```

2. **Set permissions:**
```bash
chmod 600 certs/*.key
```

3. **Konfigurasi di `traefik.yml` (EntryPoint level):**
```yaml
entryPoints:
  https:
    address: ":443"
    tls:
      certificates:
        - certFile: "/certs/odoo.maipark.com.crt"
          keyFile: "/certs/odoo.maipark.com.key"
        - certFile: "/certs/auth.maipark.com.crt"
          keyFile: "/certs/auth.maipark.com.key"
```

4. **Konfigurasi Router (tanpa certResolver):**

**Odoo:**
```yaml
http:
  routers:
    odoo-prod:
      rule: "Host(`odoo.maipark.com`)"
      entryPoints:
        - https
      service: odoo-service
      tls: {}  # Traefik akan otomatis match certificate dengan domain
```

**Keycloak:**
```yaml
http:
  routers:
    keycloak-prod:
      rule: "Host(`auth.maipark.com`)"
      entryPoints:
        - https
      service: keycloak-service
      tls: {}  # Traefik akan otomatis match certificate dengan domain
```

5. **Restart Traefik:**
```bash
docker-compose restart
```

## Metode 3: Wildcard Certificate - Satu Certificate untuk Semua Subdomain

Jika Anda punya wildcard certificate `*.maipark.com` yang bisa digunakan untuk semua subdomain.

### Setup

1. **Letakkan wildcard certificate:**
```bash
certs/
├── maipark.com.crt  # Wildcard certificate untuk *.maipark.com
└── maipark.com.key
```

2. **Konfigurasi di `traefik.yml`:**
```yaml
entryPoints:
  https:
    address: ":443"
    tls:
      certificates:
        - certFile: "/certs/maipark.com.crt"
          keyFile: "/certs/maipark.com.key"
```

3. **Konfigurasi Router (sama seperti Metode 2):**

**Odoo:**
```yaml
http:
  routers:
    odoo-prod:
      rule: "Host(`odoo.maipark.com`)"
      entryPoints:
        - https
      service: odoo-service
      tls: {}  # Akan menggunakan wildcard certificate
```

**Keycloak:**
```yaml
http:
  routers:
    keycloak-prod:
      rule: "Host(`auth.maipark.com`)"
      entryPoints:
        - https
      service: keycloak-service
      tls: {}  # Akan menggunakan wildcard certificate
```

## Metode 4: Kombinasi Let's Encrypt + Manual Certificate

Jika satu domain pakai Let's Encrypt, domain lain pakai manual certificate.

### Setup

1. **Manual certificate untuk Odoo:**
```yaml
entryPoints:
  https:
    address: ":443"
    tls:
      certificates:
        - certFile: "/certs/odoo.maipark.com.crt"
          keyFile: "/certs/odoo.maipark.com.key"
```

2. **Odoo - Manual Certificate:**
```yaml
http:
  routers:
    odoo-prod:
      rule: "Host(`odoo.maipark.com`)"
      entryPoints:
        - https
      service: odoo-service
      tls: {}  # Menggunakan manual certificate dari entryPoint
```

3. **Keycloak - Let's Encrypt:**
```yaml
http:
  routers:
    keycloak-prod:
      rule: "Host(`auth.maipark.com`)"
      entryPoints:
        - https
      service: keycloak-service
      tls:
        certResolver: letsencrypt  # Menggunakan Let's Encrypt
```

## Contoh Lengkap: Implementasi untuk Odoo dan Keycloak

### File: `dynamic/odoo.yml` (Production)

```yaml
http:
  routers:
    odoo-prod:
      rule: "Host(`odoo.maipark.com`)"
      entryPoints:
        - https
      service: odoo-service
      middlewares:
        - odoo-headers
        - odoo-compress
      tls:
        certResolver: letsencrypt  # Let's Encrypt untuk odoo.maipark.com

  services:
    odoo-service:
      loadBalancer:
        servers:
          - url: "http://odoo:8069"

  middlewares:
    odoo-headers:
      headers:
        customRequestHeaders:
          X-Forwarded-Proto: "https"
          X-Forwarded-Host: "odoo.maipark.com"
```

### File: `dynamic/keycloak.yml` (Production)

```yaml
http:
  routers:
    keycloak-prod:
      rule: "Host(`auth.maipark.com`)"
      entryPoints:
        - https
      service: keycloak-service
      middlewares:
        - keycloak-headers
        - keycloak-compress
      tls:
        certResolver: letsencrypt  # Let's Encrypt untuk auth.maipark.com

  services:
    keycloak-service:
      loadBalancer:
        servers:
          - url: "http://keycloak:8080"

  middlewares:
    keycloak-headers:
      headers:
        customRequestHeaders:
          X-Forwarded-Proto: "https"
          X-Forwarded-Host: "auth.maipark.com"
```

### File: `docker-compose.yml` (Contoh Service)

```yaml
version: '3.8'

services:
  odoo:
    image: odoo:16
    networks:
      - traefik-public
    labels:
      - "traefik.enable=true"
      - "traefik.docker.network=traefik-public"
      - "traefik.http.routers.odoo.rule=Host(`odoo.maipark.com`)"
      - "traefik.http.routers.odoo.entrypoints=https"
      - "traefik.http.routers.odoo.tls=true"
      - "traefik.http.routers.odoo.tls.certresolver=letsencrypt"
      - "traefik.http.services.odoo.loadbalancer.server.port=8069"

  keycloak:
    image: quay.io/keycloak/keycloak:latest
    networks:
      - traefik-public
    labels:
      - "traefik.enable=true"
      - "traefik.docker.network=traefik-public"
      - "traefik.http.routers.keycloak.rule=Host(`auth.maipark.com`)"
      - "traefik.http.routers.keycloak.entrypoints=https"
      - "traefik.http.routers.keycloak.tls=true"
      - "traefik.http.routers.keycloak.tls.certresolver=letsencrypt"
      - "traefik.http.services.keycloak.loadbalancer.server.port=8080"

networks:
  traefik-public:
    external: true
```

## Verifikasi Certificate

### Cek Certificate yang Terpasang

1. **Via Traefik Dashboard:**
   - Buka dashboard → Routers
   - Cek kolom TLS untuk melihat certificate status

2. **Via Command Line:**
```bash
# Cek certificate untuk odoo.maipark.com
openssl s_client -connect odoo.maipark.com:443 -servername odoo.maipark.com

# Cek certificate untuk auth.maipark.com
openssl s_client -connect auth.maipark.com:443 -servername auth.maipark.com
```

3. **Cek Let's Encrypt Storage:**
```bash
# Lihat semua certificates di acme.json
cat acme/acme.json | jq '.letsencrypt.Certificates'
```

## Troubleshooting

### Certificate tidak ter-generate untuk salah satu domain

1. **Cek DNS:**
   ```bash
   dig odoo.maipark.com
   dig auth.maipark.com
   ```

2. **Cek port 80 terbuka** (untuk Let's Encrypt challenge)

3. **Cek logs:**
   ```bash
   docker logs traefik-prod | grep -i acme
   ```

### Manual certificate tidak match dengan domain

1. **Cek certificate domain:**
   ```bash
   openssl x509 -in certs/odoo.maipark.com.crt -noout -text | grep -A 1 "Subject:"
   ```

2. **Pastikan certificate sesuai dengan domain di router rule**

### Multiple certificates conflict

- Traefik akan otomatis match certificate dengan domain
- Jika ada multiple certificates, Traefik akan pilih yang paling sesuai
- Untuk manual certificates, pastikan certificate file name jelas

## Best Practices

1. **Production:** Gunakan Let's Encrypt (otomatis, gratis, auto-renew)
2. **Multiple Domains:** Let's Encrypt akan generate certificate terpisah untuk setiap domain
3. **Wildcard:** Gunakan wildcard certificate jika punya banyak subdomain
4. **Manual:** Hanya jika ada requirement khusus (internal CA, corporate certificate)

## Ringkasan

| Metode | Odoo Certificate | Keycloak Certificate | Auto-Renew |
|--------|-----------------|----------------------|------------|
| Let's Encrypt | Auto generate | Auto generate | ✅ Yes |
| Manual (Separate) | `odoo.crt` | `auth.crt` | ❌ Manual |
| Wildcard | `*.maipark.com` | `*.maipark.com` | ❌ Manual |
| Kombinasi | Manual | Let's Encrypt | Partial |

**Recommended:** Gunakan Let's Encrypt untuk semua domain - paling mudah dan otomatis!

