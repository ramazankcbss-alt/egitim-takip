import 'dart:ui' show Rect;

import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

import 'kitap_katalog.dart';

/// e-Okul VBS ekran görüntüsünden okunan bilgiler.
class EkranSonucu {
  final sinavlar = <OkunanSinav>[];
  final yilSonlari = <OkunanYilSonu>[];
  final notlar = <OkunanNot>[];

  /// Notlar e-Okul'un tam "Ders Notları" tablosundan mı okundu? Öyleyse o
  /// derslerin tabloda olmayan kayıtlı notları yanlış aktarılmış demektir.
  bool tamTablo = false;

  bool get bos => sinavlar.isEmpty && yilSonlari.isEmpty && notlar.isEmpty;
  int get adet => sinavlar.length + yilSonlari.length + notlar.length;

  /// Başka bir sonucu tekrarsız ekler (aynı not için yenisi geçerli olur).
  void ekle(EkranSonucu d) {
    if (d.tamTablo) tamTablo = true;
    for (final x in d.sinavlar) {
      if (!sinavlar.any((y) => y.ders == x.ders && y.tarih == x.tarih)) sinavlar.add(x);
    }
    for (final x in d.yilSonlari) {
      yilSonlari.removeWhere((y) => y.yil == x.yil);
      yilSonlari.add(x);
    }
    yilSonlari.sort((a, b) => a.yil.compareTo(b.yil));
    for (final x in d.notlar) {
      notlar.removeWhere((y) => y.ayni(x));
      notlar.add(x);
    }
  }
}

class OkunanSinav {
  OkunanSinav(this.ders, this.tarih);
  final String ders;
  final DateTime tarih;
}

class OkunanYilSonu {
  OkunanYilSonu(this.yil, this.sinif, this.not);
  final String yil;
  final String sinif;
  final double not;
}

class OkunanNot {
  OkunanNot(this.ders, this.tur, this.sira, this.not, [this.donem]);
  final String ders;
  final String tur; // yazili | performans | proje
  final int sira;
  final double not;
  final int? donem; // sayfada belirtilmişse

  bool ayni(OkunanNot o) =>
      o.ders == ders && o.tur == tur && o.sira == sira && o.donem == donem;
}

class _Satir {
  _Satir(this.metin, this.kutu);
  final String metin;
  final Rect kutu;
  double get y => kutu.center.dy;
}

const _aylar = {
  'ocak': 1,
  'subat': 2,
  'mart': 3,
  'nisan': 4,
  'mayis': 5,
  'haziran': 6,
  'temmuz': 7,
  'agustos': 8,
  'eylul': 9,
  'ekim': 10,
  'kasim': 11,
  'aralik': 12,
};

/// OCR'dan gelen ders adını uygulamadaki ders adına çevirir; ders değilse null.
String? dersAdiBul(String metin) {
  final k = KitapKatalog.kelimelereAyir(metin).join(' ');
  if (k.isEmpty) return null;
  if (k.contains('ahlak ve vatandaslik')) return 'Ahlak ve Vatandaşlık Eğitimi';
  if (k.contains('cevre egitimi')) return 'Çevre Eğitimi';
  if (k.contains('gorgu kurallari')) return 'Görgü Kuralları ve Nezaket';
  if (k.contains('matematik uygulamalari')) return 'Matematik Uygulamaları';
  if (k.contains('inkilap') || k.contains('ataturkculuk')) return 'T.C. İnkılap Tarihi';
  if (k.contains('din kulturu') || k.startsWith('din ')) return 'Din Kültürü';
  if (k.contains('turkce')) return 'Türkçe';
  if (k.contains('matematik')) return 'Matematik';
  if (k.contains('fen bilimleri')) return 'Fen Bilimleri';
  if (k.contains('ingilizce') || k.contains('yabanci dil')) return 'İngilizce';
  if (k.contains('beden egitimi')) return 'Beden Eğitimi ve Spor';
  if (k.contains('teknoloji ve tasarim') && k.contains('muzik')) {
    return 'Müzik / Teknoloji ve Tasarım';
  }
  if (k.contains('teknoloji ve tasarim')) return 'Teknoloji ve Tasarım';
  if (k.contains('muzik')) return 'Müzik';
  if (k.contains('gorsel sanatlar')) return 'Görsel Sanatlar';
  if (k.contains('bilisim')) return 'Bilişim Teknolojileri';
  if (k.contains('rehberlik')) return 'Rehberlik';
  if (k.contains('sosyal bilgiler')) return 'Sosyal Bilgiler';
  if (k.contains('peygamberimizin') || k.contains('kuran')) return 'Seçmeli Din';
  return null;
}

/// Ekran görüntülerindeki yazıları okur ve ayrıştırır (cihaz üzerinde çalışır).
class EkranOkuyucu {
  EkranOkuyucu._();

  static Future<EkranSonucu> oku(List<String> dosyalar) async {
    final tanima = TextRecognizer(script: TextRecognitionScript.latin);
    final sonuc = EkranSonucu();
    try {
      for (final yol in dosyalar) {
        final metin = await tanima.processImage(InputImage.fromFilePath(yol));
        final satirlar = <_Satir>[
          for (final b in metin.blocks)
            for (final l in b.lines)
              if (l.text.trim().isNotEmpty) _Satir(l.text.trim(), l.boundingBox),
        ]..sort((a, b) => a.y.compareTo(b.y));
        final kelimeler = [
          for (final b in metin.blocks)
            for (final l in b.lines)
              for (final e in l.elements) (e.text.trim(), e.boundingBox),
        ];
        // Ders notları tablosuysa yalnızca tablo okunur: alttaki açıklama
        // yazılarındaki tarih ve sayılar sınav ya da not sanılmasın.
        if (notTablosuOku(kelimeler, sonuc)) continue;
        _sinavTarihleri(satirlar, sonuc);
        _yilSonlari(satirlar, sonuc);
        _notlar(satirlar, sonuc);
      }
    } finally {
      await tanima.close();
    }
    return sonuc;
  }

  /// e-Okul "Öğrencinin Ders Notları" tablosunun ekran görüntüsü.
  /// Sütunlar başlık yazılarından bulunur (Sınav Puanları | Projeler | Ders
  /// Etkinliklerine Katılım); alttaki 1-2-3 rakamlarını yazı tanıma çoğu zaman
  /// atladığı için onlara güvenilmez. Ort. ve Puan sütunları not sayılmaz.
  /// Görüntü bu tablo değilse false döner.
  static bool notTablosuOku(List<(String, Rect)> kelimeler, EkranSonucu out) {
    final el = [
      for (final e in kelimeler)
        if (e.$1.trim().isNotEmpty) (e.$1.trim(), _katla(e.$1), e.$2),
    ];
    Rect? projeler;
    for (final e in el) {
      if (e.$2 == 'projeler') {
        projeler = e.$3;
        break;
      }
    }
    if (projeler == null) return false;
    final pj = projeler;
    final baslik = el
        .where((e) => (e.$3.center.dy - pj.center.dy).abs() < pj.height)
        .toList()
      ..sort((a, b) => a.$3.left.compareTo(b.$3.left));
    Rect? sinav, puanlari, katilim;
    double? etkinlikSol;
    for (final e in baslik) {
      if (e.$2.contains('sinav')) sinav ??= e.$3;
      if (e.$2.contains('puanlari')) puanlari ??= e.$3;
      if (e.$2.contains('katilim')) katilim ??= e.$3;
      if (e.$3.left >= pj.right) etkinlikSol ??= e.$3.left;
    }
    if (sinav == null || puanlari == null) return false;
    // Tablo bulundu ama sütunlar belirsiz: tahminle yanlış not yazma.
    if (katilim == null || etkinlikSol == null) return true;

    final x0 = sinav.left - pj.height * 0.5;
    final x1 = (puanlari.right + pj.left) / 2;
    final x2 = (pj.right + etkinlikSol) / 2;
    final x3 = katilim.right + pj.height * 0.3;
    (String, int)? sutun(double x) {
      if (x < x0 || x > x3) return null;
      if (x < x1) return ('yazili', (x - x0) / (x1 - x0) < 0.6 ? 1 : 2);
      if (x < x2) return ('proje', (x - x1) / (x2 - x1) < 0.5 ? 1 : 2);
      final o = (x - x2) / (x3 - x2);
      return ('performans', o < 0.37 ? 1 : (o < 0.69 ? 2 : 3));
    }

    // Başlığın altını satırlara ayır
    final govde = el.where((e) => e.$3.center.dy > pj.bottom).toList()
      ..sort((a, b) => a.$3.center.dy.compareTo(b.$3.center.dy));
    final satirlar = <List<(String, String, Rect)>>[];
    for (final e in govde) {
      if (satirlar.isNotEmpty) {
        final r = satirlar.last;
        final y = r.map((x) => x.$3.center.dy).reduce((a, b) => a + b) / r.length;
        if ((e.$3.center.dy - y).abs() < pj.height * 0.7) {
          r.add(e);
          continue;
        }
      }
      satirlar.add([e]);
    }
    var basladi = false;
    for (final r in satirlar) {
      r.sort((a, b) => a.$3.left.compareTo(b.$3.left));
      final ad = r.where((e) => e.$3.center.dx < x0).map((e) => e.$1).join(' ');
      final k = _katla(ad);
      if (k.contains('not hesaplama') || k.startsWith('onemli')) break; // tablo bitti
      final ders = dersAdiBul(ad);
      if (ders == null) continue;
      basladi = true;
      for (final e in r) {
        final s = sutun(e.$3.center.dx);
        final v = s == null ? null : _notDegeri(e.$1);
        if (s == null || v == null) continue;
        final n = OkunanNot(ders, s.$1, s.$2, v);
        out.notlar.removeWhere((x) => x.ayni(n));
        out.notlar.add(n);
      }
    }
    if (basladi) out.tamTablo = true;
    return true;
  }

  static final _tarihRe = RegExp(r'(\d{1,2})\s*([A-Za-zÇĞİÖŞÜçğıöşü]+)\s*(20\d\d)');
  static final _sayiTarihRe = RegExp(r'(?<!\d)(\d{1,2})[./](\d{1,2})[./](20\d\d)(?!\d)');

  static DateTime? _tarih(String s) {
    final n = _sayiTarihRe.firstMatch(s);
    if (n != null) {
      final g = int.parse(n.group(1)!), a = int.parse(n.group(2)!);
      if (g >= 1 && g <= 31 && a >= 1 && a <= 12) {
        return DateTime(int.parse(n.group(3)!), a, g);
      }
    }
    final m = _tarihRe.firstMatch(s);
    if (m == null) return null;
    final ay = _aylar[KitapKatalog.kelimelereAyir(m.group(2)!).join()];
    if (ay == null) return null;
    final g = int.parse(m.group(1)!);
    if (g < 1 || g > 31) return null;
    return DateTime(int.parse(m.group(3)!), ay, g);
  }

  /// "DİN KÜLTÜRÜ VE AHLAK BİLGİSİ" satırının hemen altındaki
  /// "13 Kasım 2026 Cuma" satırı -> sınav.
  static void _sinavTarihleri(List<_Satir> s, EkranSonucu out) {
    for (var i = 0; i < s.length; i++) {
      final t = _tarih(s[i].metin);
      if (t == null) continue;
      // Üstteki en yakın ders adı satırı
      for (var j = i - 1; j >= 0 && j >= i - 3; j--) {
        if (_tarih(s[j].metin) != null) break;
        final ders = dersAdiBul(s[j].metin);
        if (ders != null) {
          if (!out.sinavlar.any((x) => x.ders == ders && x.tarih == t)) {
            out.sinavlar.add(OkunanSinav(ders, t));
          }
          break;
        }
      }
    }
  }

  /// "2022-2023   4. Sınıf   Yıl Sonu Notu 96,4445" satırları.
  static void _yilSonlari(List<_Satir> s, EkranSonucu out) {
    final yilRe = RegExp(r'(20\d\d)\s*[-–]\s*(20\d\d)');
    final sinifRe = RegExp(r'(\d{1,2})\s*\.\s*S[ıiIİ1l]n[ıiIİ1l]f', caseSensitive: false);
    final notRe = RegExp(r'^(\d{2,3})[,.](\d{1,4})$');
    final yillar = s.where((x) => yilRe.hasMatch(x.metin)).toList();
    if (yillar.isEmpty) return;
    final siniflar = s.where((x) => sinifRe.hasMatch(x.metin)).toList();
    final notlar = s.where((x) => notRe.hasMatch(x.metin.replaceAll(' ', ''))).toList();
    for (final y in yillar) {
      final ym = yilRe.firstMatch(y.metin)!;
      final yil = '${ym.group(1)}-${ym.group(2)}';
      // Aynı satırda (dikeyde en yakın) sınıf ve not
      _Satir? enYakin(List<_Satir> l) {
        _Satir? b;
        for (final x in l) {
          final fark = (x.y - y.y).abs();
          if (fark > y.kutu.height * 3) continue;
          if (b == null || fark < (b.y - y.y).abs()) b = x;
        }
        return b;
      }

      final sn = enYakin(siniflar);
      final nt = enYakin(notlar);
      if (nt == null) continue;
      final notM = notRe.firstMatch(nt.metin.replaceAll(' ', ''))!;
      final deger = double.tryParse('${notM.group(1)}.${notM.group(2)}');
      if (deger == null || deger > 100) continue;
      final sinif = sn == null ? '' : '${sinifRe.firstMatch(sn.metin)!.group(1)}. Sınıf';
      if (!out.yilSonlari.any((x) => x.yil == yil)) {
        out.yilSonlari.add(OkunanYilSonu(yil, sinif, deger));
      }
    }
  }

  /// Not Bilgileri ekranı: ders başlığı ve altındaki "1. Sınav 85",
  /// "Performans 1  90" gibi satırlar ya da ders adıyla aynı satırdaki notlar.
  static void _notlar(List<_Satir> s, EkranSonucu out) {
    // Yakın yükseklikteki satırları tek satır yap (soldan sağa).
    final satirlar = <List<_Satir>>[];
    for (final x in s) {
      if (satirlar.isNotEmpty) {
        final son = satirlar.last;
        final ort = son.map((e) => e.y).reduce((a, b) => a + b) / son.length;
        if ((x.y - ort).abs() < x.kutu.height * 0.6) {
          son.add(x);
          continue;
        }
      }
      satirlar.add([x]);
    }
    final metinler = satirlar
        .map((r) => (List.of(r)..sort((a, b) => a.kutu.left.compareTo(b.kutu.left)))
            .map((e) => e.metin)
            .join(' '))
        .toList();

    final sayiRe = RegExp(r'(?<![\d.,])(\d{1,3})(?:[.,](\d{1,2}))?(?![\d.,])');
    String? ders;
    final sayac = <String, int>{};
    for (final m in metinler) {
      if (_tarih(m) != null) continue;
      if (RegExp(r'20\d\d\s*[-–]\s*20\d\d').hasMatch(m)) continue;
      final d = dersAdiBul(m);
      final kucuk = KitapKatalog.kelimelereAyir(m).join(' ');
      final tur = kucuk.contains('performans')
          ? 'performans'
          : (kucuk.contains('proje') ? 'proje' : 'yazili');

      // Satırdaki 0-100 arası sayılar (sıra numaraları "1." hariç)
      final temiz = m.replaceAll(RegExp(r'\b\d\s*\.\s*(?=[A-Za-zÇĞİÖŞÜçğıöşü])'), '');
      final sayilar = <double>[];
      for (final x in sayiRe.allMatches(temiz)) {
        final v = double.tryParse('${x.group(1)}.${x.group(2) ?? '0'}');
        if (v != null && v >= 0 && v <= 100) sayilar.add(v);
      }

      if (d != null) {
        ders = d;
        // Ders adıyla aynı satırda notlar: hepsi sırayla yazılı sayılır.
        for (final v in sayilar) {
          final k = '$d|yazili';
          sayac[k] = (sayac[k] ?? 0) + 1;
          out.notlar.add(OkunanNot(d, 'yazili', sayac[k]!, v));
        }
        continue;
      }
      if (ders == null || sayilar.isEmpty) continue;
      final siraM = RegExp(r'(\d)\s*\.').firstMatch(m);
      final k = '$ders|$tur';
      final sira = siraM != null ? int.parse(siraM.group(1)!) : (sayac[k] ?? 0) + 1;
      sayac[k] = sira;
      out.notlar.add(OkunanNot(ders, tur, sira, sayilar.last));
    }
  }

  // -------------------------------------------------------------------------
  // e-Okul web sayfası (uygulama içi tarayıcı) metninden ayrıştırma.
  // Her satır, tablo satırıysa hücreleri; değilse tek elemanlı listedir.
  // -------------------------------------------------------------------------
  static EkranSonucu metinOku(List<List<String>> satirlar) {
    final out = EkranSonucu();
    _metinNotKartlari(satirlar, out);
    if (out.notlar.isNotEmpty) {
      out.tamTablo = true;
      return out;
    }
    final rows = <List<String>>[
      for (final r in satirlar)
        if (r.isNotEmpty && !r.first.startsWith('@') && r.any((c) => c.trim().isNotEmpty)) [for (final c in r) c.trim()],
    ];
    _metinEokulNotTablosu(rows, out);
    if (out.notlar.isNotEmpty) {
      out.tamTablo = true;
      return out;
    }
    _metinSinavlar(rows, out);
    _metinYilSonlari(rows, out);
    if (out.notlar.isEmpty) _metinNotTablosu(rows, out);
    if (out.notlar.isEmpty) _metinNotSatirlari(rows, out);
    return out;
  }

  /// Mobil görünümdeki ders kartları: ['@NOT', ders, sıra, sınav, proje,
  /// etkinlik]. Aynı dersin kartı ikinci kez gelirse 2. dönemdir; tek takım
  /// varsa dönem açık sekmeden (['@DONEM', 'II. Dönem Ders Notları']) alınır.
  static void _metinNotKartlari(List<List<String>> satirlar, EkranSonucu out) {
    var ilkDonem = 1;
    for (final r in satirlar) {
      if (r.length == 2 && r.first == '@DONEM' && RegExp(r'^(ii|2) donem').hasMatch(_katla(r[1]))) {
        ilkDonem = 2;
      }
    }
    final gorulen = <String, int>{}; // ders|sıra -> kaçıncı kez
    final okunan = <(String, String, int, double, int)>[];
    for (final r in satirlar) {
      if (r.length < 6 || r.first != '@NOT') continue;
      final ders = dersAdiBul(r[1]);
      final sira = int.tryParse(r[2]);
      if (ders == null || sira == null) continue;
      final kez = gorulen.update('${r[1]}|$sira', (v) => v + 1, ifAbsent: () => 1);
      for (final (i, tur) in const [(3, 'yazili'), (4, 'proje'), (5, 'performans')]) {
        final v = _notDegeri(r[i]);
        if (v != null) okunan.add((ders, tur, sira, v, kez));
      }
    }
    final ikiDonem = gorulen.values.any((v) => v > 1);
    for (final (ders, tur, sira, v, kez) in okunan) {
      final n = OkunanNot(ders, tur, sira, v, ikiDonem ? (kez > 1 ? 2 : 1) : ilkDonem);
      out.notlar.removeWhere((x) => x.ayni(n));
      out.notlar.add(n);
    }
  }

  /// e-Okul VBS "Öğrencinin Ders Notları" (IOV02002) tablosu:
  /// DERSLER | Sınav 1 | Sınav 2 | Proje 1 | Proje 2 | Etkinlik 1 | 2 | 3 | Ort. | Puan | Muaf.
  /// Başlık iki satırdır (ikinci satır yalnızca sıra numaraları). I. ve II. dönem
  /// tabloları sayfada sırayla durur; her başlık bir sonraki dönemi başlatır.
  static void _metinEokulNotTablosu(List<List<String>> rows, EkranSonucu out) {
    const turler = [
      ('yazili', 1), ('yazili', 2), ('proje', 1), ('proje', 2),
      ('performans', 1), ('performans', 2), ('performans', 3),
    ];
    var donem = 0;
    var tabloda = false;
    for (final r in rows) {
      final k = r.map(_katla).toList();
      if (k.isNotEmpty && k.first == 'dersler' && k.any((c) => c.contains('sinav puan'))) {
        donem++;
        tabloda = true;
        continue;
      }
      if (!tabloda) continue;
      // Tablonun bittiği yer: tek hücreli uzun metin (ör. "Not Hesaplama Yöntemi")
      if (r.length < 8) {
        if (r.length == 1 && r.first.length > 25) tabloda = false;
        continue;
      }
      final ders = dersAdiBul(r.first);
      if (ders == null) continue;
      for (var i = 0; i < turler.length && i + 1 < r.length; i++) {
        final v = _notDegeri(r[i + 1]);
        if (v == null) continue;
        final (tur, sira) = turler[i];
        final n = OkunanNot(ders, tur, sira, v, donem > 2 ? 2 : donem);
        out.notlar.removeWhere((x) => x.ayni(n));
        out.notlar.add(n);
      }
    }
  }

  static String _katla(String s) => KitapKatalog.kelimelereAyir(s).join(' ');

  static double? _notDegeri(String c) {
    final m = RegExp(r'^(\d{1,3})(?:[.,](\d{1,4}))?$').firstMatch(c.trim());
    if (m == null) return null;
    final v = double.tryParse('${m.group(1)}.${m.group(2) ?? '0'}');
    return (v != null && v >= 0 && v <= 100) ? v : null;
  }

  /// Ders adı ile tarih aynı satırda ya da ders adı bir üst satırda.
  static void _metinSinavlar(List<List<String>> rows, EkranSonucu out) {
    void ekle(String ders, DateTime t) {
      if (!out.sinavlar.any((x) => x.ders == ders && x.tarih == t)) {
        out.sinavlar.add(OkunanSinav(ders, t));
      }
    }

    for (var i = 0; i < rows.length; i++) {
      final metin = rows[i].join(' ');
      final t = _tarih(metin);
      if (t == null) continue;
      String? ders;
      for (final c in rows[i]) {
        if (_tarih(c) != null && c.length < 30) continue;
        ders = dersAdiBul(c);
        if (ders != null) break;
      }
      if (ders == null) {
        for (var j = i - 1; j >= 0 && j >= i - 3; j--) {
          final ust = rows[j].join(' ');
          if (_tarih(ust) != null) break;
          ders = dersAdiBul(ust);
          if (ders != null) break;
        }
      }
      if (ders != null) ekle(ders, t);
    }
  }

  /// "2022-2023 | 4. Sınıf | 96,4445" (aynı satırda ya da alt alta).
  static void _metinYilSonlari(List<List<String>> rows, EkranSonucu out) {
    final yilRe = RegExp(r'(20\d\d)\s*[-–/]\s*(20\d\d)');
    final sinifRe = RegExp(r'(\d{1,2})\s*\.?\s*S[ıiIİ]n[ıiIİ]f', caseSensitive: false);
    final ondalikRe = RegExp(r'(?<![\d.,])(\d{2,3})[,.](\d{2,4})(?![\d.,])');
    for (var i = 0; i < rows.length; i++) {
      final metin = rows[i].join(' ');
      final ym = yilRe.firstMatch(metin);
      if (ym == null) continue;
      // Yıl satırı + en fazla 3 alt satır (yeni bir yıl gelene kadar)
      final parca = StringBuffer(metin.replaceFirst(ym.group(0)!, ' '));
      for (var j = i + 1; j < rows.length && j <= i + 3; j++) {
        final alt = rows[j].join(' ');
        if (yilRe.hasMatch(alt)) break;
        parca.write(' $alt');
      }
      final p = parca.toString();
      double? not;
      for (final m in ondalikRe.allMatches(p)) {
        final v = double.tryParse('${m.group(1)}.${m.group(2)}');
        if (v != null && v <= 100) {
          not = v;
          break;
        }
      }
      if (not == null) continue;
      final sm = sinifRe.firstMatch(p);
      final yil = '${ym.group(1)}-${ym.group(2)}';
      out.yilSonlari.removeWhere((x) => x.yil == yil);
      out.yilSonlari.add(OkunanYilSonu(yil, sm == null ? '' : '${sm.group(1)}. Sınıf', not));
    }
    out.yilSonlari.sort((a, b) => a.yil.compareTo(b.yil));
  }

  static final _donemRe = RegExp(r'(?:^|\s)([12])\s+donem');

  /// Tek başına "1. Dönem" / "2. DÖNEM NOTLARI" gibi bir başlık satırı mı?
  static int? _donemBasligi(List<String> r) {
    if (r.length > 2) return null;
    final k = _katla(r.join(' '));
    if (k.length > 40) return null;
    final m = _donemRe.firstMatch(k);
    return m == null ? null : int.parse(m.group(1)!);
  }

  /// Başlık hücresinden (tür, sıra, dönem); not sütunu değilse null.
  static (String, int?, int?)? _sutunTuru(String baslik) {
    var k = _katla(baslik);
    if (k.isEmpty) return null;
    if (k.contains('ortalama') || k.contains('puan') || k.contains('toplam')) return null;
    int? donem;
    final dm = _donemRe.firstMatch(k);
    if (dm != null) {
      donem = int.parse(dm.group(1)!);
      k = k.replaceFirst(_donemRe, ' ');
    }
    final sira = int.tryParse(RegExp(r'(\d)').firstMatch(k)?.group(1) ?? '');
    if (k.contains('performans')) return ('performans', sira, donem);
    if (k.contains('proje')) return ('proje', sira, donem);
    if (k.contains('sinav') || k.contains('yazili')) return ('yazili', sira, donem);
    return null;
  }

  /// Ders | 1. Sınav | 2. Sınav | 1. Performans | ... başlıklı tablo.
  static void _metinNotTablosu(List<List<String>> rows, EkranSonucu out) {
    Map<int, (String, int, int?)>? sutunlar;
    int? donem;
    for (final r in rows) {
      final db = _donemBasligi(r);
      if (db != null) {
        donem = db;
        continue;
      }
      if (r.length >= 2) {
        final eslesen = <int, (String, int?, int?)>{};
        for (var i = 0; i < r.length; i++) {
          final t = _sutunTuru(r[i]);
          if (t != null) eslesen[i] = t;
        }
        final dersVar = r.any((c) => dersAdiBul(c) != null);
        if (eslesen.length >= 2 && !dersVar) {
          // Sırası yazmayan sütunlara türü içinde sırayla numara ver
          final sayac = <String, int>{};
          sutunlar = {};
          for (final e in eslesen.entries) {
            final (tur, sira, sd) = e.value;
            final k = '$tur|$sd';
            final s = sira ?? (sayac[k] ?? 0) + 1;
            sayac[k] = s;
            sutunlar[e.key] = (tur, s, sd);
          }
          continue;
        }
      }
      if (sutunlar == null || r.length < 2) continue;
      if (_tarih(r.join(' ')) != null) continue;
      final ders = dersAdiBul(r.first) ?? (r.length > 1 ? dersAdiBul(r[1]) : null);
      if (ders == null) continue;
      for (final e in sutunlar.entries) {
        if (e.key >= r.length) continue;
        final v = _notDegeri(r[e.key]);
        if (v == null) continue;
        final (tur, sira, sd) = e.value;
        final n = OkunanNot(ders, tur, sira, v, sd ?? donem);
        out.notlar.removeWhere((x) => x.ayni(n));
        out.notlar.add(n);
      }
    }
  }

  /// Başlıksız düzen: ders adı satırı, altında "1. Sınav 85" gibi satırlar
  /// ya da ders adıyla aynı satırda sıralı notlar.
  static void _metinNotSatirlari(List<List<String>> rows, EkranSonucu out) {
    final yilRe = RegExp(r'20\d\d\s*[-–/]\s*20\d\d');
    String? ders;
    int? donem;
    final sayac = <String, int>{};
    for (final r in rows) {
      final m = r.join(' ');
      if (_tarih(m) != null || yilRe.hasMatch(m)) continue;
      final db = _donemBasligi(r);
      if (db != null) {
        donem = db;
        sayac.clear();
        continue;
      }
      final d = dersAdiBul(r.first.isNotEmpty ? r.first : m);
      final kucuk = _katla(m);
      final tur = kucuk.contains('performans')
          ? 'performans'
          : (kucuk.contains('proje') ? 'proje' : 'yazili');
      final hucreler = r.length > 1 ? r : m.split(RegExp(r'\s+'));
      final sayilar = <double>[];
      for (final c in hucreler) {
        final v = _notDegeri(c);
        if (v != null) sayilar.add(v);
      }
      if (d != null) {
        ders = d;
        for (final v in sayilar) {
          final k = '$d|yazili';
          sayac[k] = (sayac[k] ?? 0) + 1;
          out.notlar.add(OkunanNot(d, 'yazili', sayac[k]!, v, donem));
        }
        continue;
      }
      if (ders == null || sayilar.isEmpty) continue;
      if (!(kucuk.contains('sinav') ||
          kucuk.contains('yazili') ||
          kucuk.contains('performans') ||
          kucuk.contains('proje'))) {
        continue;
      }
      final siraM = RegExp(r'(\d)\s*\.').firstMatch(m);
      final dr = ders;
      final k = '$dr|$tur';
      final sira = siraM != null ? int.parse(siraM.group(1)!) : (sayac[k] ?? 0) + 1;
      sayac[k] = sira;
      // "1. Sınav 85" -> son sayı nottur
      final n = OkunanNot(dr, tur, sira, sayilar.last, donem);
      out.notlar.removeWhere((x) => x.ayni(n));
      out.notlar.add(n);
    }
  }
}
