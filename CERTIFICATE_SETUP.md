# Setup Certificate Wildcard *.maipark.com

Certificate wildcard untuk `*.maipark.com` sudah dipindahkan dan dikonfigurasi.

## ✅ File Certificate

Certificate sudah dipindahkan ke folder `certs/`:
- **Certificate:** `certs/maipark.com.crt` (wildcard `*.maipark.com` dengan CA bundle)
- **Private Key:** `certs/maipark.com.key`

## ✅ Konfigurasi

### 1. `traefik.yml` - EntryPoint Level

Certificate sudah dikonfigurasi di entryPoint `https`:
```yaml
entryPoints:
  https:
    address: ":443"
    tls:
      certificates:
        - certFile: "/certs/maipark.com.crt"
          keyFile: "/certs/maipark.com.key"
```

### 2. `dynamic/keycloak.yml` - Router Level

Router Keycloak sudah dikonfigurasi untuk menggunakan certificate:
```yaml
keycloak-prod:
  rule: "Host(`auth.maipark.com`)"
  entryPoints:
    - https
  tls: {}  # Traefik akan otomatis match certificate dengan domain
```

### 3. `dynamic/odoo.yml` - Router Level

Router Odoo sudah dikonfigurasi untuk menggunakan certificate:
```yaml
odoo-prod:
  rule: "Host(`odoo.maipark.com`)"
  entryPoints:
    - https
  tls: {}  # Traefik akan otomatis match certificate dengan domain
```

## 🚀 Cara Menggunakan

### Restart Traefik

```bash
docker-compose -f docker-compose.prod.yml restart
```

### Verifikasi Certificate

```bash
# Cek certificate untuk auth.maipark.com
openssl s_client -connect auth.maipark.com:443 -servername auth.maipark.com < /dev/null 2>/dev/null | openssl x509 -noout -subject -dates

# Cek certificate untuk odoo.maipark.com
openssl s_client -connect odoo.maipark.com:443 -servername odoo.maipark.com < /dev/null 2>/dev/null | openssl x509 -noout -subject -dates
```

## 📋 Domain yang Didukung

Wildcard certificate `*.maipark.com` mendukung semua subdomain:
- ✅ `auth.maipark.com` (Keycloak)
- ✅ `odoo.maipark.com` (Odoo)
- ✅ `api.maipark.com` (.NET Core - jika dikonfigurasi)
- ✅ `*.maipark.com` (semua subdomain lainnya)

## 🔄 Alternatif: Gunakan Let's Encrypt

Jika ingin menggunakan Let's Encrypt untuk domain tertentu:

1. **Uncomment `certResolver` di router:**
```yaml
tls:
  certResolver: letsencrypt
```

2. **Let's Encrypt akan generate certificate terpisah** untuk domain tersebut
3. **Wildcard certificate tetap tersedia** untuk domain lain yang tidak menggunakan certResolver

## 📝 Catatan

- Certificate wildcard sudah include CA bundle (integrated certificate)
- Certificate valid untuk semua subdomain `*.maipark.com`
- Tidak perlu konfigurasi tambahan per domain
- Certificate akan otomatis digunakan oleh Traefik untuk semua router yang menggunakan entryPoint `https`

## 🆘 Troubleshooting

### Certificate tidak ter-load

1. **Cek file ada:**
   ```bash
   ls -lh certs/maipark.com.*
   ```

2. **Cek permission:**
   ```bash
   chmod 600 certs/maipark.com.key
   ```

3. **Cek logs:**
   ```bash
   docker logs traefik-prod | grep -i tls
   ```

### Certificate tidak match dengan domain

- Pastikan domain menggunakan format `*.maipark.com`
- Wildcard certificate hanya valid untuk subdomain, bukan root domain `maipark.com`

