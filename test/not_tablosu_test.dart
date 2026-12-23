import 'dart:ui';

import 'package:egitim_takip/services/ekran_okuyucu.dart';
import 'package:flutter_test/flutter_test.dart';

// e-Okul "Öğrencinin Ders Notları" ekran görüntüsünden okunan kelimeler ve
// konumları (sol, üst, genişlik, yükseklik).
const _k = <(String, int, int, int, int)>[
  ('DERSLER', 166, 28, 75, 13),
  ('Sınav', 408, 28, 44, 13),
  ('Puanları', 457, 27, 65, 14),
  ('Projeler', 533, 27, 62, 18),
  ('Ders', 605, 28, 36, 13),
  ('Etkinliklerine', 647, 27, 102, 14),
  ('Katılım', 755, 27, 55, 14),
  ('Proje/Ders', 821, 28, 86, 17),
  ('Etk', 913, 27, 25, 14),
  ('Puan', 948, 28, 39, 13),
  ('/', 993, 28, 7, 15),
  ('Muaf', 1006, 27, 42, 14),
  ('1', 441, 68, 6, 13),
  ('2', 503, 68, 10, 13),
  ('1', 542, 68, 5, 13),
  ('2', 577, 68, 9, 13),
  ('1', 638, 68, 6, 13),
  ('2', 713, 68, 10, 13),
  ('3', 778, 68, 9, 13),
  ('Ort.', 865, 68, 28, 13),
  ('Puan', 950, 68, 40, 13),
  ('Muaf', 1005, 67, 42, 14),
  ('BEDEN', 9, 108, 55, 13),
  ('EĞİTİMİ', 71, 104, 64, 17),
  ('VE', 141, 108, 21, 13),
  ('SPOR', 168, 108, 45, 13),
  ('100', 431, 108, 29, 13),
  ('100', 628, 108, 29, 13),
  ('100', 865, 108, 29, 13),
  ('100', 956, 108, 29, 13),
  ('DİN', 9, 144, 28, 16),
  ('KÜLTÜRÜ', 44, 144, 75, 16),
  ('VE', 125, 147, 21, 13),
  ('AHLAK', 151, 147, 58, 13),
  ('BİLGİSİ', 215, 147, 57, 13),
  ('89', 436, 147, 19, 13),
  ('89', 961, 147, 18, 13),
  ('FEN', 9, 186, 31, 13),
  ('BİLİMLERİ', 47, 183, 82, 16),
  ('89', 436, 186, 19, 13),
  ('89', 961, 186, 18, 13),
  ('MATEMATİK', 9, 225, 101, 13),
  ('88', 436, 225, 19, 13),
  ('88', 961, 225, 19, 13),
  ('MÜZİK', 9, 260, 54, 17),
  ('100', 431, 264, 29, 13),
  ('100', 956, 264, 29, 13),
  ('95', 436, 303, 19, 13),
  ('95', 961, 303, 19, 13),
  ('SEÇMELİ', 9, 303, 72, 17),
  ('AHLAK', 88, 303, 57, 13),
  ('VE', 151, 303, 21, 13),
  ('VATANDAŞLIK', 177, 303, 117, 18),
  ('EĞİTİMİ', 301, 300, 63, 16),
  ('SEÇMELİ', 9, 342, 72, 17),
  ('ÇEVRE', 88, 342, 54, 17),
  ('EĞİTİMİ', 149, 338, 63, 17),
  ('VE', 219, 342, 21, 13),
  ('İKLİM', 247, 338, 44, 17),
  ('DEĞİŞİKLİĞİ', 299, 338, 98, 22),
  ('100', 431, 342, 29, 13),
  ('100', 956, 342, 29, 13),
  ('SEÇMELİ', 9, 381, 72, 17),
  ('GÖRGÜ', 88, 378, 59, 16),
  ('KURALLARI', 154, 381, 92, 13),
  ('VE', 253, 381, 21, 13),
  ('NEZAKET', 280, 381, 78, 13),
  ('100', 431, 381, 29, 13),
  ('100', 956, 381, 29, 13),
  ('86', 436, 420, 19, 13),
  ('86', 961, 420, 19, 13),
  ('T.C.', 8, 420, 29, 13),
  ('İNKILAP', 45, 416, 66, 17),
  ('TARİHİ', 116, 417, 55, 16),
  ('VE', 177, 420, 22, 13),
  ('ATATÜRKÇÜLÜK', 204, 417, 134, 20),
  ('TEKNOLOJİ', 8, 459, 94, 13),
  ('VE', 109, 459, 21, 13),
  ('TASARIM', 135, 459, 76, 13),
  ('100', 431, 459, 29, 13),
  ('100', 956, 459, 29, 13),
  ('TÜRKÇE', 8, 495, 67, 20),
  ('(*)', 81, 496, 18, 19),
  ('98,5', 429, 498, 33, 16),
  ('98,50', 949, 498, 43, 16),
  ('YABANCI', 8, 537, 74, 13),
  ('DİL', 89, 537, 26, 13),
  ('(4)', 121, 535, 18, 19),
  ('88,75', 424, 537, 43, 15),
  ('88,75', 949, 537, 43, 16),
  ('Not', 3, 607, 27, 13),
  ('Hesaplama', 37, 606, 91, 18),
  ('Yöntemi', 134, 607, 66, 13),
  ('ari', 16, 631, 56, 9),
  ('anda', 79, 634, 39, 6),
  ('anan', 125, 634, 39, 6),
  ('a,', 299, 633, 75, 7),
  ('Mi', 442, 633, 18, 7),
  ('m,', 628, 633, 29, 7),
  ('a,', 798, 633, 69, 7),
];

const _beklenen = {
  'Beden Eğitimi ve Spor|yazili|1': 100.0,
  'Beden Eğitimi ve Spor|performans|1': 100.0,
  'Din Kültürü|yazili|1': 89.0,
  'Fen Bilimleri|yazili|1': 89.0,
  'Matematik|yazili|1': 88.0,
  'Müzik|yazili|1': 100.0,
  'Ahlak ve Vatandaşlık Eğitimi|yazili|1': 95.0,
  'Çevre Eğitimi|yazili|1': 100.0,
  'Görgü Kuralları ve Nezaket|yazili|1': 100.0,
  'T.C. İnkılap Tarihi|yazili|1': 86.0,
  'Teknoloji ve Tasarım|yazili|1': 100.0,
  'Türkçe|yazili|1': 98.5,
  'İngilizce|yazili|1': 88.75,
};

Map<String, double> _harita(EkranSonucu s) =>
    {for (final n in s.notlar) '${n.ders}|${n.tur}|${n.sira}': n.not};

List<(String, Rect)> _kelimeler(bool Function((String, int, int, int, int)) f) => [
      for (final k in _k)
        if (f(k))
          (k.$1, Rect.fromLTWH(k.$2.toDouble(), k.$3.toDouble(), k.$4.toDouble(), k.$5.toDouble())),
    ];

void main() {
  test('Ekran görüntüsü: not tablosu', () {
    final s = EkranSonucu();
    expect(EkranOkuyucu.notTablosuOku(_kelimeler((_) => true), s), isTrue);
    expect(_harita(s), _beklenen);
    expect(s.tamTablo, isTrue);
  });

  test('Ekran görüntüsü: başlıktaki 1-2-3 rakamları okunmasa da', () {
    final s = EkranSonucu();
    final k = _kelimeler((k) => !(k.$3 < 90 && RegExp(r'^\d$').hasMatch(k.$1)));
    expect(EkranOkuyucu.notTablosuOku(k, s), isTrue);
    expect(_harita(s), _beklenen);
  });

  test('e-Okul sayfası: not tablosu', () {
    final s = EkranOkuyucu.metinOku([
      ['DERSLER', 'Sınav Puanları', 'Projeler', 'Ders Etkinliklerine Katılım', 'Proje/Ders Etk', 'Puan / Muaf'],
      ['1', '2', '1', '2', '1', '2', '3', 'Ort.', 'Puan', 'Muaf'],
      ['BEDEN EĞİTİMİ VE SPOR', '100', '', '', '', '100', '', '', '100', '100', '-'],
      ['TÜRKÇE (*)', '98,5', '', '', '', '', '', '', '', '98,50', '-'],
      ['SEÇMELİ ÇEVRE EĞİTİMİ VE İKLİM DEĞİŞİKLİĞİ', '100', '', '', '', '', '', '', '', '100', '-'],
      ['Madde 27-(2) a) (Değişik:RG-31/1/2018-30318)'],
    ]);
    expect(_harita(s), {
      'Beden Eğitimi ve Spor|yazili|1': 100.0,
      'Beden Eğitimi ve Spor|performans|1': 100.0,
      'Türkçe|yazili|1': 98.5,
      'Çevre Eğitimi|yazili|1': 100.0,
    });
    expect(s.sinavlar, isEmpty);
    expect(s.notlar.every((n) => n.donem == 1), isTrue);
  });

  test('e-Okul sayfası: mobil ders kartları', () {
    final s = EkranOkuyucu.metinOku([
      ['1', '88', '', '', ''],
      ['@NOT', 'BEDEN EĞİTİMİ VE SPOR', '1', '100', '', '100'],
      ['@NOT', 'BEDEN EĞİTİMİ VE SPOR', '2', '', '', ''],
      ['@NOT', 'MATEMATİK', '1', '88', '', ''],
      ['@NOT', 'SEÇMELİ AHLAK VE VATANDAŞLIK EĞİTİMİ', '1', '95', '', ''],
      ['@NOT', 'YABANCI DİL (*)', '1', '88,75', '', ''],
      ['@NOT', 'MATEMATİK', '1', '', '', ''],
      ['@DONEM', 'I. Dönem Ders Notları'],
      ['(Değişik:RG-31/1/2018-30318)'],
    ]);
    expect(_harita(s), {
      'Beden Eğitimi ve Spor|yazili|1': 100.0,
      'Beden Eğitimi ve Spor|performans|1': 100.0,
      'Matematik|yazili|1': 88.0,
      'Ahlak ve Vatandaşlık Eğitimi|yazili|1': 95.0,
      'İngilizce|yazili|1': 88.75,
    });
    expect(s.notlar.every((n) => n.donem == 1), isTrue);
  });
}
