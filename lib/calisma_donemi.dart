import 'osym.dart';

/// Birden çok hedefi (ALES, KPSS, AÖF dersleri) birlikte yürüten profiller için
/// AÖF dersleri ve sınav takvimine göre ders ağırlıkları.

/// Açıköğretim Adalet programında takip edilen dersler (her biri 8 ünite).
const aofAdaletDersleri = [
  'Anayasa Hukuku (AÖF)',
  'Ceza Hukuku Bilgisi (AÖF)',
  'Atatürk İlkeleri ve İnkılap Tarihi I (AÖF)',
  'Türk Dili I (AÖF)',
];

const _uniteler = [
  'Ünite 1', 'Ünite 2', 'Ünite 3', 'Ünite 4', 'Ünite 5', 'Ünite 6', 'Ünite 7', 'Ünite 8',
  'Çıkmış sorular',
];

/// AÖF dersi ise konu (ünite) listesi, değilse null.
List<String>? aofKonulari(String ders) => ders.endsWith('(AÖF)') ? _uniteler : null;

/// Konuları sabit olan dersler: AÖF üniteleri ve KPSS A Grubu alan dersleri.
List<String>? sabitKonular(String ders) => aofKonulari(ders) ?? kpssAKonulari[ders];

class CalismaDonemi {
  const CalismaDonemi(this.ad, this.son, this.agirliklar);
  final String ad;

  /// Dönemin son günü (dahil).
  final DateTime son;

  /// Ders -> 0-1 ağırlık; listede olmayan dersler bu dönemde plana girmez.
  final Map<String, double> agirliklar;

  /// Dersin bu dönemdeki ağırlığı. Takvimde hiç geçmeyen, kullanıcının sonradan
  /// eklediği dersler her dönemde orta ağırlıkla plana girer.
  double agirlik(String ders) =>
      agirliklar[ders] ?? (_takvimDersleri.contains(ders) ? 0 : 0.4);
}

final _takvimDersleri = {
  for (final d in [_ales, _aof, _kpss]) ...d.agirliklar.keys,
};

final _ales = CalismaDonemi('ALES ağırlıklı', DateTime(2027, 4, 18), const {
  'Matematik': 1.0,
  'Türkçe': 0.9,
  'Geometri': 0.45,
  'Tarih': 0.2,
  'Anayasa Hukuku (AÖF)': 0.2,
});

final _aof = CalismaDonemi('Adalet dersleri ağırlıklı', DateTime(2027, 8, 21), const {
  'Anayasa Hukuku (AÖF)': 1.0,
  'Ceza Hukuku Bilgisi (AÖF)': 1.0,
  'Atatürk İlkeleri ve İnkılap Tarihi I (AÖF)': 0.5,
  'Türk Dili I (AÖF)': 0.45,
  'Matematik': 0.4,
  'Türkçe': 0.35,
  'Tarih': 0.4,
  'Coğrafya': 0.35,
  'Vatandaşlık': 0.3,
});

final _kpss = CalismaDonemi('KPSS ağırlıklı', DateTime(2027, 9, 12), const {
  'Türkçe': 1.0,
  'Matematik': 0.9,
  'Tarih': 1.0,
  'Coğrafya': 0.8,
  'Vatandaşlık': 0.5,
  'Güncel Bilgiler': 0.4,
  'Geometri': 0.2,
});

/// Hedefin [gun] tarihindeki çalışma dönemi; dönemi olmayan hedeflerde ya da
/// takvim bittiğinde null (dersler eşit ağırlıkla planlanır).
CalismaDonemi? calismaDonemi(String hedef, DateTime gun) {
  final g = DateTime(gun.year, gun.month, gun.day);
  final p = hedefParcalari(hedef);
  final cok = birlesikMi(hedef) && p.length > 1;
  final donemler = [
    if (cok && p.contains('ALES')) _ales,
    if (p.contains('ADL')) _aof,
    if (cok && p.contains('KPSS')) _kpss,
  ];
  for (final d in donemler) {
    if (!g.isAfter(d.son)) return d;
  }
  return null;
}
