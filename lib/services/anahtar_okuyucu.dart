import 'dart:io';

import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

/// Sayfada okunan bir sözcük ve yeri.
class OkunanSozcuk {
  const OkunanSozcuk(this.yazi, this.sol, this.ust, this.sag, this.alt);
  final String yazi;
  final double sol, ust, sag, alt;
  double get boy => alt - ust;
  double get orta => (ust + alt) / 2;
}

class _Kayit {
  _Kayit(this.no, this.s);
  final int no;
  final OkunanSozcuk s;
  int? harf;
  bool iptal = false;
}

/// Bir testin sayfadan okunan anahtarı.
class OkunanBolum {
  final Map<int, int> harfler = {}; // soru sırası (0'dan) -> şık
  final Set<int> iptaller = {};
}

/// Cevap anahtarı tablosunu çözer ("1. D  26. B ..."). Testler yan yana, alt
/// alta ya da ikişerli dizilmiş olabilir; okuma sırasıyla döner. Emin
/// olunamayan soru boş bırakılır.
List<OkunanBolum> anahtarCoz(List<OkunanSozcuk> sozcukler, int enCokBolum) {
  final noRe = RegExp(r'^(\d{1,3})\s*[.,:)\-]?$');
  final bitisik = RegExp(r'^(\d{1,3})\s*[.,:)\-]\s*([A-Ea-e])[.,]?$');
  final harfRe = RegExp(r'^([A-Ea-e])[.,]?$');
  final iptalRe = RegExp(r'^[iıİI]ptal', caseSensitive: false);
  final kayitlar = <_Kayit>[], harfler = <OkunanSozcuk>[];
  int harfNo(String h) => 'ABCDE'.indexOf(h.toUpperCase());

  for (final s in sozcukler) {
    final t = s.yazi.trim();
    final b = bitisik.firstMatch(t);
    if (b != null) {
      kayitlar.add(_Kayit(int.parse(b[1]!), s)..harf = harfNo(b[2]!));
      continue;
    }
    final n = noRe.firstMatch(RegExp(r'^[lI|][.,]$').hasMatch(t) ? '1.' : t);
    if (n != null) {
      kayitlar.add(_Kayit(int.parse(n[1]!), s));
    } else if (harfRe.hasMatch(t) || iptalRe.hasMatch(t)) {
      harfler.add(s);
    }
  }
  // Her numaranın sağındaki en yakın şık; arada başka numara olmamalı.
  for (final k in kayitlar.where((k) => k.harf == null)) {
    bool ayniSatir(OkunanSozcuk h) => (h.orta - k.s.orta).abs() < 0.6 * k.s.boy;
    OkunanSozcuk? en;
    for (final h in harfler) {
      final uzak = h.sol - k.s.sag;
      if (!ayniSatir(h) || uzak < -0.4 * k.s.boy || uzak > 5 * k.s.boy) continue;
      if (en == null || h.sol < en.sol) en = h;
    }
    if (en == null) continue;
    final e = en;
    if (kayitlar.any((x) => x != k && ayniSatir(x.s) && x.s.sol > k.s.sol && x.s.sol < e.sol)) {
      continue;
    }
    if (iptalRe.hasMatch(e.yazi.trim())) {
      k.iptal = true;
    } else {
      k.harf = harfNo(e.yazi.trim()[0]);
    }
  }
  // Tarih, sayfa numarası gibi yalnız sayıları at.
  kayitlar.removeWhere((k) => k.no < 1 || (k.harf == null && !k.iptal));
  if (kayitlar.length < 5) return const [];

  // Her testin başı: 1. sorunun yeri (okunamadıysa 2. ya da 3.).
  var baslar = <_Kayit>[];
  var basNo = 1;
  for (var n = 1; n <= 3; n++) {
    final l = kayitlar.where((k) => k.no == n).toList();
    if (l.length > baslar.length && l.length <= enCokBolum) {
      baslar = l;
      basNo = n;
    }
  }
  if (baslar.isEmpty) return const [];
  baslar.sort((a, b) => a.s.orta.compareTo(b.s.orta));
  final satirlar = <List<_Kayit>>[];
  for (final b in baslar) {
    if (satirlar.isNotEmpty &&
        (b.s.orta - satirlar.last.first.s.orta).abs() < 1.5 * b.s.boy) {
      satirlar.last.add(b);
    } else {
      satirlar.add([b]);
    }
  }
  for (final s in satirlar) {
    s.sort((a, b) => a.s.sag.compareTo(b.s.sag));
  }
  final sirali = [for (final s in satirlar) ...s];
  final sonuc = [for (final _ in sirali) OkunanBolum()];
  final celiski = [for (final _ in sirali) <int>{}];

  for (final k in kayitlar) {
    final boy = k.s.boy;
    var satir = satirlar.first;
    for (final s in satirlar) {
      if (s.first.s.orta - (basNo - 1) * 3 * boy <= k.s.orta + 0.8 * boy) satir = s;
    }
    var bas = satir.first;
    for (final b in satir) {
      if (b.s.sag <= k.s.sag + 1.5 * boy) bas = b;
    }
    final i = sirali.indexOf(bas), q = k.no - 1;
    if (celiski[i].contains(q)) continue;
    final eski = sonuc[i].harfler[q];
    if ((eski != null && eski != k.harf) || (eski == null && sonuc[i].iptaller.contains(q) && !k.iptal)) {
      sonuc[i].harfler.remove(q);
      sonuc[i].iptaller.remove(q);
      celiski[i].add(q);
    } else if (k.iptal) {
      sonuc[i].iptaller.add(q);
    } else {
      sonuc[i].harfler[q] = k.harf!;
    }
  }
  return sonuc;
}

/// Sayfa görüntüsünü telefonda (çevrimdışı) okur.
Future<List<OkunanBolum>> anahtarOku(String resim, int enCokBolum) async {
  final tanima = TextRecognizer(script: TextRecognitionScript.latin);
  try {
    final r = await tanima.processImage(InputImage.fromFilePath(resim));
    return anahtarCoz([
      for (final b in r.blocks)
        for (final s in b.lines)
          for (final e in s.elements)
            OkunanSozcuk(e.text, e.boundingBox.left, e.boundingBox.top, e.boundingBox.right,
                e.boundingBox.bottom),
    ], enCokBolum);
  } finally {
    await tanima.close();
    try {
      await File(resim).delete();
    } catch (_) {}
  }
}
