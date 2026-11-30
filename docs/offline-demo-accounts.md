# Akun Demo Offline

Aplikasi menyiapkan akun demo berikut di SQLite lokal:

| Email | Role |
| --- | --- |
| `admin@teamly.com` | Project Manager |
| `nafaucha@gmail.com` | Frontend Developer / anggota |

Kredensial tidak disimpan di source code atau database. Atur password ketika
membangun APK melalui `--dart-define`:

```sh
flutter build apk --release \
  --dart-define=TEAMLY_DEMO_MANAGER_PASSWORD='<password-manager>' \
  --dart-define=TEAMLY_DEMO_MEMBER_PASSWORD='<password-member>'
```

Login dan pendaftaran lokal menjadi fallback ketika backend tidak dapat
dijangkau, endpoint tidak ditemukan (404), atau backend merespons 5xx. Error
kredensial (seperti 401) tetap ditampilkan dan tidak dialihkan ke login lokal.

Pendaftaran baru juga dapat dilakukan tanpa backend; akun lokal langsung aktif
dan password disimpan sebagai hash PBKDF2. Akun baru menjadi Project Manager
untuk project yang dibuatnya.

SQLite menyimpan workspace bersama pada instalasi/perangkat yang sama, sehingga
perubahan terlihat saat berganti akun di perangkat tersebut. Tanpa backend,
data tidak tersinkron otomatis ke perangkat lain.

Tautan Google Docs disimpan secara lokal, tetapi membuka dan mengedit dokumen
Google tetap memerlukan internet serta akun Google yang memiliki akses.
