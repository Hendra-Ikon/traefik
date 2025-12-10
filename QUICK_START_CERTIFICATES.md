# Quick Start: Implementasi Certificates untuk Odoo & Keycloak

Panduan cepat untuk setup certificates untuk dua domain: `odoo.maipark.com` dan `auth.maipark.com`.

## ✅ Metode Recommended: Let's Encrypt (Otomatis)

Ini adalah cara termudah - Traefik akan otomatis generate certificate terpisah untuk setiap domain.

### Langkah 1: Setup Environment

Edit `.env.prod`:
```bash
ACME_EMAIL=admin@maipark.com
```

### Langkah 2: Konfigurasi Sudah Siap! ✅

File konfigurasi sudah dikonfigurasi dengan benar:

**`dynamic/odoo.yml`:**
- Domain: `odoo.maipark.com`
- Certificate: `certResolver: letsencrypt` ✅

**`dynamic/keycloak.yml`:**
- Domain: `auth.maipark.com`
- Certificate: `certResolver: letsencrypt` ✅

### Langkah 3: Pastikan DNS Sudah Di-Set

```bash
# Cek DNS
dig odoo.maipark.com
dig auth.maipark.com
```

Kedua domain harus pointing ke IP server Traefik.

### Langkah 4: Jalankan Traefik

```bash
docker-compose -f docker-compose.prod.yml up -d
```

### Langkah 5: Akses Domain

1. Akses `https://odoo.maipark.com` - Traefik akan otomatis generate certificate
2. Akses `https://auth.maipark.com` - Traefik akan otomatis generate certificate

**Hasil:**
- ✅ Certificate untuk `odoo.maipark.com` otomatis ter-generate
- ✅ Certificate untuk `auth.maipark.com` otomatis ter-generate
- ✅ Semua disimpan di `acme/acme.json`
- ✅ Auto-renew setiap 60 hari

## 🔍 Verifikasi

### Cek Certificate di Dashboard

1. Buka Traefik Dashboard
2. Lihat tab "Routers"
3. Cek router `odoo-prod` dan `keycloak-prod`
4. Kolom TLS harus menunjukkan status "Success"

### Cek via Command Line

```bash
# Cek certificate Odoo
openssl s_client -connect odoo.maipark.com:443 -servername odoo.maipark.com < /dev/null 2>/dev/null | openssl x509 -noout -subject -dates

# Cek certificate Keycloak
openssl s_client -connect auth.maipark.com:443 -servername auth.maipark.com < /dev/null 2>/dev/null | openssl x509 -noout -subject -dates
```

### Cek Let's Encrypt Storage

```bash
# Lihat semua certificates
cat acme/acme.json | jq '.letsencrypt.Certificates[] | .domain.main'
```

## 📝 Jika Menggunakan Manual Certificates

Jika Anda punya certificate sendiri untuk setiap domain:

### 1. Letakkan Certificates

```bash
certs/
├── odoo.maipark.com.crt
├── odoo.maipark.com.key
├── auth.maipark.com.crt
└── auth.maipark.com.key
```

### 2. Edit `traefik.yml`

Uncomment bagian TLS:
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

### 3. Edit `dynamic/odoo.yml` dan `dynamic/keycloak.yml`

Hapus `certResolver: letsencrypt` dan ganti dengan:
```yaml
tls: {}  # Traefik akan otomatis match certificate dengan domain
```

### 4. Restart Traefik

```bash
docker-compose restart
```

## 🆘 Troubleshooting

### Certificate tidak ter-generate

1. **Cek DNS:**
   ```bash
   dig odoo.maipark.com
   dig auth.maipark.com
   ```

2. **Cek port 80 terbuka** (untuk Let's Encrypt challenge):
   ```bash
   sudo ufw allow 80/tcp
   ```

3. **Cek logs:**
   ```bash
   docker logs traefik-prod | grep -i acme
   ```

### Error "acme: error"

- Pastikan domain sudah pointing ke server
- Pastikan port 80 tidak diblokir firewall
- Cek email di `.env.prod` sudah benar

## 📚 Dokumentasi Lengkap

Lihat **[MULTIPLE_CERTIFICATES.md](MULTIPLE_CERTIFICATES.md)** untuk:
- Metode lain (wildcard, kombinasi)
- Detail konfigurasi
- Best practices

