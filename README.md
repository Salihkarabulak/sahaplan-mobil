# SahaPlan Mobil

SahaPlan halı saha rezervasyon uygulamasının (Django) **sadeleştirilmiş Flutter mobil sürümü**.
Sunucu gerektirmez; tüm veriler telefonda **SQLite** (`sqflite`) ile tutulur.

## Ekranlar

| Ekran | Ne yapar |
|---|---|
| Saha listesi | Aktif halı sahaları listeler (ilk açılışta 3 örnek saha gelir) |
| Saha takvimi | Önümüzdeki 7 gün için saatleri gösterir: boş / dolu / geçmiş (gece yarısından sonra kapanan sahalar dahil) |
| Rezervasyon talebi | Ad soyad + telefon alır, `TKP-XXXXXX` takip kodu üretir |
| Yönetim (PIN: `1234`) | Bekleyen talepleri onaylar/reddeder, onaylananları listeler ve iptal eder, saha ekler, düzenler ve siler, sahayı aktif/pasif yapar |

## Django projesinden farkları

Basit tutmak için çıkarılanlar: sunucu ve kullanıcı girişi, saat dilimi kapatma (abone/bakım),
takip koduyla sorgulama ve iptal, raporlama, KVKK maskeleme.
Korunan iş kuralları: telefon doğrulaması (`^0?5\d{9}$`), aynı saate tek aktif rezervasyon,
reddedilen saatin yeniden alınabilmesi.

## Klasör yapısı

```
lib/
  main.dart                     uygulama girişi
  models/saha.dart              Saha modeli
  models/rezervasyon.dart       Rezervasyon modeli + durumlar
  data/veritabani.dart          SQLite tabloları ve tüm sorgular
  data/db_fabrika*.dart         platforma göre SQLite sürücüsü (mobil / masaüstü / web)
  screens/                      ekranlar
  utils/tarih.dart              tarih yardımcıları
test/                           veritabanı ve arayüz testleri
```

## Çalıştırma

```
flutter pub get
flutter test
flutter run -d chrome      # tarayıcıda
flutter run                # bağlı Android telefon / emülatörde (Android Studio gerekir)
```
