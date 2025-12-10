# Panduan Certificate Management di Traefik

Panduan lengkap untuk menambahkan dan mengelola SSL/TLS certificates di Traefik.

## Struktur Folder Certificates

```
traefik/
├── certs/          # Folder untuk manual certificates (self-signed atau custom)
│   ├── custom.crt  # Certificate file
│   └── custom.key  # Private key file
└── acme/           # Folder untuk Let's Encrypt certificates (otomatis)
    └── acme.json   # File storage Let's Encrypt (auto-generated)
```

## Metode 1: Let's Encrypt (Otomatis) - Recommended untuk Production

Let's Encrypt adalah cara termudah dan gratis untuk mendapatkan SSL certificate. Traefik akan otomatis generate dan renew certificate.

### Setup Let's Encrypt

1. **Edit `traefik.yml`** - Certificate resolver sudah dikonfigurasi:

```yaml
certificatesResolvers:
  letsencrypt:
    acme:
      email: "${ACME_EMAIL}"  # Email Anda (wajib)
      storage: "/acme/acme.json"
      httpChallenge:
        entryPoint: http
```

2. **Set Environment Variable** di `.env.prod`:

```bash
ACME_EMAIL=admin@yourdomain.com
```

3. **Gunakan di Router** - Tambahkan label atau konfigurasi:

**Via Docker Labels:**
```yaml
labels:
  - "traefik.http.routers.myapp.rule=Host(`myapp.yourdomain.com`)"
  - "traefik.http.routers.myapp.entrypoints=https"
  - "traefik.http.routers.myapp.tls=true"
  - "traefik.http.routers.myapp.tls.certresolver=letsencrypt"
```

**Via Dynamic Configuration:**
```yaml
http:
  routers:
    myapp:
      rule: "Host(`myapp.yourdomain.com`)"
      entryPoints:
        - https
      tls:
        certResolver: letsencrypt
```

4. **Pastikan Port 80 dan 443 Terbuka** - Let's Encrypt perlu akses ke port 80 untuk challenge.

5. **Jalankan Traefik** - Certificate akan otomatis di-generate saat pertama kali diakses.

### Let's Encrypt Staging (untuk Testing)

Untuk testing tanpa rate limit, gunakan staging server:

```yaml
certificatesResolvers:
  letsencrypt:
    acme:
      email: "test@example.com"
      storage: "/acme/acme.json"
      httpChallenge:
        entryPoint: http
      caServer: "https://acme-staging-v02.api.letsencrypt.org/directory"
```

## Metode 2: Manual Certificates (Self-Signed atau Custom)

Untuk development/testing atau jika Anda punya certificate sendiri.

### A. Self-Signed Certificate (untuk Development)

1. **Generate Self-Signed Certificate:**

```bash
cd traefik/certs

# Generate private key
openssl genrsa -out selfsigned.key 2048

# Generate certificate (valid 365 hari)
openssl req -new -x509 -key selfsigned.key -out selfsigned.crt -days 365 \
  -subj "/CN=localhost" \
  -addext "subjectAltName=DNS:localhost,DNS:*.localhost,IP:127.0.0.1"

# Atau dengan multiple domains
openssl req -new -x509 -key selfsigned.key -out selfsigned.crt -days 365 \
  -subj "/CN=maipark.local" \
  -addext "subjectAltName=DNS:maipark.local,DNS:*.maipark.local,DNS:localhost,DNS:*.localhost"
```

2. **Konfigurasi di `traefik.yml`:**

```yaml
entryPoints:
  https:
    address: ":443"
    tls:
      certificates:
        - certFile: "/certs/selfsigned.crt"
          keyFile: "/certs/selfsigned.key"
```

3. **Restart Traefik:**

```bash
docker-compose -f docker-compose.dev.yml restart
```

### B. Custom Certificate (dari CA atau Internal)

1. **Letakkan Certificate Files:**

```bash
# Copy certificate dan key ke folder certs/
cp your-certificate.crt traefik/certs/custom.crt
cp your-private-key.key traefik/certs/custom.key

# Set permissions
chmod 600 traefik/certs/custom.key
```

2. **Konfigurasi di `traefik.yml`:**

```yaml
entryPoints:
  https:
    address: ":443"
    tls:
      certificates:
        - certFile: "/certs/custom.crt"
          keyFile: "/certs/custom.key"
```

3. **Multiple Certificates:**

Jika punya beberapa certificates untuk domain berbeda:

```yaml
entryPoints:
  https:
    address: ":443"
    tls:
      certificates:
        - certFile: "/certs/domain1.crt"
          keyFile: "/certs/domain1.key"
        - certFile: "/certs/domain2.crt"
          keyFile: "/certs/domain2.key"
```

## Metode 3: Per-Domain Certificate (via Dynamic Configuration)

Untuk menggunakan certificate berbeda per domain:

1. **Buat file di `dynamic/certificates.yml`:**

```yaml
tls:
  certificates:
    - certFile: /certs/domain1.crt
      keyFile: /certs/domain1.key
      stores:
        - default
    - certFile: /certs/domain2.crt
      keyFile: /certs/domain2.key
      stores:
        - default
```

2. **Gunakan di Router:**

```yaml
http:
  routers:
    myapp:
      rule: "Host(`myapp.yourdomain.com`)"
      entryPoints:
        - https
      tls:
        # Traefik akan otomatis match certificate dengan domain
        # atau gunakan certResolver untuk Let's Encrypt
        certResolver: letsencrypt
```

## Contoh Lengkap: Setup Certificate untuk Production

### File: `traefik.yml`

```yaml
entryPoints:
  http:
    address: ":80"
    http:
      redirections:
        entryPoint:
          to: https
          scheme: https
          permanent: true

  https:
    address: ":443"
    # Let's Encrypt akan otomatis handle certificates
    # Atau uncomment untuk manual certificates:
    # tls:
    #   certificates:
    #     - certFile: "/certs/custom.crt"
    #       keyFile: "/certs/custom.key"

certificatesResolvers:
  letsencrypt:
    acme:
      email: "${ACME_EMAIL}"
      storage: "/acme/acme.json"
      httpChallenge:
        entryPoint: http
```

### File: `.env.prod`

```bash
ACME_EMAIL=admin@yourdomain.com
```

### Service dengan Certificate:

```yaml
# docker-compose.yml
services:
  myapp:
    labels:
      - "traefik.enable=true"
      - "traefik.docker.network=traefik-public"
      - "traefik.http.routers.myapp.rule=Host(`myapp.yourdomain.com`)"
      - "traefik.http.routers.myapp.entrypoints=https"
      - "traefik.http.routers.myapp.tls=true"
      - "traefik.http.routers.myapp.tls.certresolver=letsencrypt"
```

## Troubleshooting

### Certificate tidak ter-generate (Let's Encrypt)

1. **Cek port 80 dan 443 terbuka:**
   ```bash
   sudo ufw allow 80/tcp
   sudo ufw allow 443/tcp
   ```

2. **Cek DNS sudah pointing ke server:**
   ```bash
   dig yourdomain.com
   ```

3. **Cek logs:**
   ```bash
   docker logs traefik-prod | grep -i acme
   ```

4. **Cek file acme.json:**
   ```bash
   cat traefik/acme/acme.json
   ```

### Self-Signed Certificate Warning di Browser

Ini normal untuk self-signed certificate. Browser akan warning karena certificate tidak signed oleh trusted CA. Untuk development, ini bisa diabaikan atau:
- Klik "Advanced" → "Proceed to site"
- Atau tambahkan certificate ke trusted store browser

### Certificate Expired

**Let's Encrypt:** Otomatis renew setiap 60 hari. Tidak perlu action.

**Manual Certificate:** Perlu renew manual:
```bash
# Generate ulang certificate
openssl req -new -x509 -key custom.key -out custom.crt -days 365

# Restart Traefik
docker-compose restart
```

### Multiple Certificates untuk Multiple Domains

Gunakan Let's Encrypt dengan certResolver - Traefik akan otomatis generate certificate untuk setiap domain.

## Best Practices

1. **Production:** Gunakan Let's Encrypt (gratis, auto-renew)
2. **Development:** Gunakan self-signed atau nonaktifkan SSL
3. **Internal/Corporate:** Gunakan custom certificate dari internal CA
4. **Backup:** Backup `acme/acme.json` secara berkala
5. **Security:** Set permission `600` untuk private key files

## Quick Reference

| Metode | Use Case | Setup Complexity | Auto-Renew |
|--------|----------|------------------|------------|
| Let's Encrypt | Production | Easy | ✅ Yes |
| Self-Signed | Development | Easy | ❌ Manual |
| Custom CA | Corporate/Internal | Medium | ❌ Manual |

