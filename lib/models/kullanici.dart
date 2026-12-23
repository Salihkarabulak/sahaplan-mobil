import 'veritabani_kaydi.dart';

/// Giris yapmis bir hesabin ata sinifi.
/// Giris yapilmamis ziyaretci bu siniftan turemez; o durumda kullanici null kalir.
/// [Musteri] ve [Yonetici] ayni [Kullanici] tipi uzerinden kullanilir.
abstract class Kullanici extends VeritabaniKaydi {
  const Kullanici({this.id, required this.kullaniciAdi, required this.sifre});

  @override
  final int? id;

  final String kullaniciAdi;

  /// Yerel demo icin duz metin tutulur. Gercek uygulamada hash gerekir.
  final String sifre;

  /// Ekranda gosterilen rol adi. Alt sinif kendi metnini verir.
  String get rolAdi;

  /// Veritabaninda tutulan rol kodu: MUSTERI veya YONETICI.
  String get rolKodu;

  /// Giristen sonra acilacak alt menu basliklari.
  /// Alt sinif kendi menusunu dondurur; cagiran taraf rol kontrolu yapmaz.
  List<String> get menuBasliklari;

  /// Yonetici menusunu acar mi? Alt sinif override eder.
  bool get yoneticiMi;

  @override
  Map<String, Object?> toMap() => {
    'id': id,
    'kullanici_adi': kullaniciAdi,
    'sifre': sifre,
    'rol': rolKodu,
  };

  /// Satirdaki role gore [Musteri] veya [Yonetici] uretir.
  /// Donus tipi [Kullanici] oldugu icin cagiran taraf alt sinifi bilmek zorunda degildir.
  factory Kullanici.fromMap(Map<String, Object?> m) {
    final id = m['id'] as int?;
    final kullaniciAdi = m['kullanici_adi'] as String;
    final sifre = m['sifre'] as String;
    return switch (m['rol'] as String) {
      'YONETICI' => Yonetici(id: id, kullaniciAdi: kullaniciAdi, sifre: sifre),
      'MUSTERI' => Musteri(id: id, kullaniciAdi: kullaniciAdi, sifre: sifre),
      final rol => throw ArgumentError('Bilinmeyen rol: $rol'),
    };
  }
}

/// Rezervasyon yapan hesap. Menusu Sahalar, Rezervasyonlarim ve Hesap'tir.
class Musteri extends Kullanici {
  const Musteri({super.id, required super.kullaniciAdi, required super.sifre});

  @override
  String get rolAdi => 'Müşteri';

  @override
  String get rolKodu => 'MUSTERI';

  @override
  List<String> get menuBasliklari => const [
    'Sahalar',
    'Rezervasyonlarım',
    'Hesap',
  ];

  @override
  bool get yoneticiMi => false;
}

/// Talepleri ve sahalari yoneten hesap.
/// Menusu Talepler, Onaylananlar, Sahalar ve Hesap'tir.
class Yonetici extends Kullanici {
  const Yonetici({super.id, required super.kullaniciAdi, required super.sifre});

  @override
  String get rolAdi => 'Yönetici';

  @override
  String get rolKodu => 'YONETICI';

  @override
  List<String> get menuBasliklari => const [
    'Talepler',
    'Onaylananlar',
    'Sahalar',
    'Hesap',
  ];

  @override
  bool get yoneticiMi => true;
}
