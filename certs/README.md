# Traefik Certificates Directory

## Cara Menggunakan File Certificate (.crt dan .key)

1. **Copy file certificate ke direktori ini:**
   ```bash
   cp maipark.com.crt ./certs/
   cp maipark.com.key ./certs/
   ```

2. **Set permission yang benar:**
   ```bash
   chmod 600 ./certs/maipark.com.key
   chmod 644 ./certs/maipark.com.crt
   ```

3. **Struktur File**

   - `maipark.com.crt` - Certificate file
   - `maipark.com.key` - Private key file

## Catatan

- File `.key` harus memiliki permission 600 (read/write untuk owner saja)
- File `.crt` harus memiliki permission 644 (read untuk semua)
- Jangan commit file certificate dan key ke git repository!

