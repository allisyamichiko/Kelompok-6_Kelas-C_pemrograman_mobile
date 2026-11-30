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

Login lokal digunakan sebagai fallback ketika backend tidak dapat dijangkau
atau merespons dengan error server. Error kredensial dari backend tetap
ditampilkan dan tidak dialihkan ke login lokal.

SQLite menyimpan workspace bersama pada instalasi/perangkat yang sama, sehingga
perubahan terlihat saat berganti akun di perangkat tersebut. Tanpa backend,
data tidak tersinkron otomatis ke perangkat lain.
