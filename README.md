# SahaPlan Mobil

SahaPlan, halı saha rezervasyon uygulamasının **Flutter mobil sürümüdür**.
Sunucu yoktur. Sahalar, hesaplar ve rezervasyonlar telefonda **SQLite** (`sqflite`) ile tutulur.

Girişsiz kullanıcı sahaları ve saatleri gezebilir. Rezervasyon için müşteri girişi gerekir.
Yönetici hesabı `admin` / `1234` şeklindedir. Şifre yerel demo için düz metin tutulur.

## Roller

| Rol | Ne yapar |
|---|---|
| Girişsiz ziyaretçi | Saha listesini ve takvimi görür. Boş saate basınca giriş veya kayıt istenir. |
| Müşteri | Rezervasyon talebi oluşturur, **Rezervasyonlarım** ekranında durumu izler ve uygun kaydı iptal eder. |
| Yönetici | Talebi onaylar veya reddeder, onaylanan kaydı iptal eder, saha ekler, düzenler, siler ve aktif/pasif yapar. |

Alt menü role göre değişir:

- Girişsiz: **Sahalar**, **Giriş**
- Müşteri: **Sahalar**, **Rezervasyonlarım**, **Hesap**
- Yönetici: **Talepler**, **Onaylananlar**, **Sahalar**, **Hesap**

## Müşteri akışı

Girişsiz ana ekranda aktif sahalar listelenir. İlk açılışta 3 örnek saha gelir.

![Girişsiz saha listesi](docs/images/musteri_sahalar.png)

Giriş kullanıcı adı ve şifre ile yapılır. Yeni müşteri **Kayıt Ol** ile hesap açar. Aynı kullanıcı adı ikinci kez alınamaz.

![Giriş ekranı](docs/images/giris_sayfasi.png)

![Kayıt ekranı](docs/images/kayit_ol_sayfasi.png)

Saha seçilince önümüzdeki 7 günün saatleri açılır. Yeşil kutu boş, kırmızı kutu dolu, gri kutu geçmiş saattir.
Kapanış saati açılıştan küçükse saha ertesi gün kapanır. Formda **Kapanış: ertesi gün** uyarısı çıkar. Takvimde gece yarısından sonraki saatlerin altında **ertesi gün** yazar.

![Boş saatler](docs/images/bos_saat.png)

![Dolu saatler](docs/images/dolu_saat.png)

![Geçmiş saatler](docs/images/gecmis_saat.png)

![Gece kapanış uyarısı](docs/images/gece_uyari.png)

![Gece yarısından sonraki saatler](docs/images/gece_saha.png)

Boş saate giriş yapmış müşteri basınca ad soyad ve telefon alınır. Telefon `5xxxxxxxxx` veya `05xxxxxxxxx` olmalıdır.
Aynı saate ikinci aktif rezervasyon yazılmaz.

![Rezervasyon talebi](docs/images/talep_form.png)

Talep kaydedilince durum **Beklemede** olur. Müşteri kaydı **Rezervasyonlarım** ekranından izler.

![Talep alındı](docs/images/talep_basarili.png)

Kartta durum etiketi görünür: Beklemede, Onaylandı, Reddedildi, İptal Edildi.
Bekleyen veya onaylı ve henüz bitmemiş kayıt iptal edilebilir. İptal edilen saat yeniden boşalır.

![Müşteri rezervasyonları: Beklemede, Reddedildi, İptal Edildi ve Onaylandı](docs/images/musteri_rezervasyonlar.png)

## Yönetici akışı

Yönetici `admin` / `1234` ile girince bekleyen talepler açılır. Onaylanan saat dolu kalır. Reddedilen saat yeniden alınabilir.

![Bekleyen talepler](docs/images/yonetici_talepler.png)

**Onaylananlar** sekmesinde henüz bitmemiş rezervasyon iptal edilebilir.

![Onaylanan rezervasyonlar](docs/images/yonetici_onaylananlar.png)

Yönetici **Sahalar** sekmesinde saha ekler, düzenler, siler ve sahayı müşteri listesinde gösterir veya gizler.

![Yönetici saha listesi](docs/images/yonetici_sahalar.png)

![Saha ekleme formu](docs/images/saha_ekle_form.png)

**Hesap** sekmesi kullanıcı adını ve rolü gösterir. Çıkış oturumu kapatır.

![Yönetici hesabı](docs/images/yonetici_hesap.png)

Ekran görüntüleri Chrome üzerinde alınmıştır. Görseller `docs/images/` klasöründedir.

## Django projesinden farkları

Yerel kullanıma göre sadeleştirilenler: sunucu, saat dilimi kapatma, raporlama ve KVKK maskeleme.
Takip kodu yerine müşteri kendi rezervasyonunu hesabından izler.
Korunan iş kuralları: telefon doğrulaması, aynı saate tek aktif rezervasyon, reddedilen veya iptal edilen saatin yeniden alınabilmesi.

## Klasör yapısı

```
lib/
  main.dart                      uygulama girişi ve oturum
  models/veritabani_kaydi.dart   ortak kayıt sınıfı
  models/kullanici.dart          Kullanıcı, Müşteri, Yönetici
  models/saha.dart               Saha modeli
  models/rezervasyon.dart        Rezervasyon modeli ve durumlar
  data/veritabani.dart           SQLite tabloları ve sorgular
  data/db_fabrika*.dart          platforma göre SQLite sürücüsü
  screens/                       ekranlar ve alt menü
  utils/tarih.dart               tarih ve saat gösterimi
test/                            model, veritabanı ve ekran testleri
docs/images/                     ekran görüntüleri
```

## Çalıştırma

```
flutter pub get
flutter test
flutter run -d chrome      # tarayıcıda
flutter run                # bağlı Android telefon veya emülatörde
```
