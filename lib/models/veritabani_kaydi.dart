/// SQLite tablosunda bir satira karsilik gelen kayitlarin ata sinifi.
/// Alt siniflar kendi alanlarini [toMap] ile satira cevirmek zorundadir.
abstract class VeritabaniKaydi {
  const VeritabaniKaydi();

  /// Yeni kayitta null kalir; veritabani ekledikten sonra dolar.
  int? get id;

  /// Nesneyi SQLite'in yazabilecegi sutun-deger haritasina cevirir.
  Map<String, Object?> toMap();
}
