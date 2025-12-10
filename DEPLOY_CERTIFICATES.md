# Deploy Certificates ke Server

File certificate `maipark.com.crt` dan `maipark.com.key` tidak ter-push ke Git karena ada di `.gitignore` (untuk keamanan). Gunakan salah satu metode di bawah untuk deploy ke server.

## ⚠️ Mengapa Certificate Tidak Ter-Push?

File certificate di-ignore di `.gitignore`:
```
certs/*.crt
certs/*.key
```

Ini adalah **best practice** untuk keamanan - certificate tidak boleh di-commit ke Git repository.

## 🚀 Metode Deploy

### Metode 1: Menggunakan Script Deploy (Recommended)

```bash
# Edit script dengan server path Anda
nano deploy-certificates.sh

# Jalankan script
./deploy-certificates.sh user@server:/path/to/traefik/certs

# Contoh:
./deploy-certificates.sh root@192.168.1.100:/opt/traefik/certs
```

### Metode 2: Manual dengan SCP

```bash
# Copy certificate ke server
scp certs/maipark.com.crt user@server:/path/to/traefik/certs/
scp certs/maipark.com.key user@server:/path/to/traefik/certs/

# Set permissions di server
ssh user@server "chmod 644 /path/to/traefik/certs/maipark.com.crt"
ssh user@server "chmod 600 /path/to/traefik/certs/maipark.com.key"
```

### Metode 3: Manual dengan RSYNC

```bash
# Sync certificates ke server
rsync -avz certs/maipark.com.* user@server:/path/to/traefik/certs/

# Set permissions
ssh user@server "chmod 644 /path/to/traefik/certs/maipark.com.crt && chmod 600 /path/to/traefik/certs/maipark.com.key"
```

### Metode 4: Copy Manual (Jika Server Lokal)

```bash
# Jika server di network yang sama
cp certs/maipark.com.crt /path/to/server/traefik/certs/
cp certs/maipark.com.key /path/to/server/traefik/certs/
chmod 644 /path/to/server/traefik/certs/maipark.com.crt
chmod 600 /path/to/server/traefik/certs/maipark.com.key
```

## ✅ Verifikasi di Server

Setelah deploy, verifikasi di server:

```bash
# Cek file ada
ls -lh /path/to/traefik/certs/maipark.com.*

# Cek certificate info
openssl x509 -in /path/to/traefik/certs/maipark.com.crt -noout -subject -dates

# Restart Traefik
docker-compose -f docker-compose.prod.yml restart

# Cek logs
docker logs traefik-prod | grep -i tls
```

## 🔒 Security Best Practices

1. **Jangan commit certificate ke Git** ✅ (sudah di-ignore)
2. **Gunakan SCP/RSYNC dengan SSH** untuk transfer
3. **Set permission yang benar:**
   - Certificate: `644` (readable)
   - Private key: `600` (readable hanya owner)
4. **Hapus certificate dari local** setelah deploy (opsional, untuk keamanan)

## 📝 Alternative: Force Add ke Git (TIDAK DISARANKAN)

Jika benar-benar perlu commit certificate ke Git (tidak disarankan):

```bash
# Force add certificate (tidak disarankan!)
git add -f certs/maipark.com.crt certs/maipark.com.key
git commit -m "Add certificates"
git push
```

**⚠️ Peringatan:** Jangan lakukan ini untuk production! Certificate sebaiknya tidak di-commit ke Git.

## 🔄 Automated Deployment

Untuk automated deployment, bisa menggunakan:

1. **CI/CD Pipeline** (GitHub Actions, GitLab CI, dll)
   - Deploy certificate sebagai secret
   - Copy ke server via SSH

2. **Ansible/Chef/Puppet**
   - Manage certificate sebagai secret
   - Deploy via playbook

3. **Docker Secrets** (untuk Docker Swarm)
   - Store certificate sebagai secret
   - Mount ke container

## 🆘 Troubleshooting

### Certificate tidak ter-load di server

1. **Cek file ada:**
   ```bash
   ls -lh certs/maipark.com.*
   ```

2. **Cek permission:**
   ```bash
   chmod 644 certs/maipark.com.crt
   chmod 600 certs/maipark.com.key
   ```

3. **Cek Traefik config:**
   ```bash
   grep -A 5 "certs/maipark.com" traefik.yml
   ```

4. **Restart Traefik:**
   ```bash
   docker-compose restart
   ```

### Permission denied saat copy

```bash
# Pastikan user punya akses ke folder
sudo chown -R $USER:$USER /path/to/traefik/certs/
```

