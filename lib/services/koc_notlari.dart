import 'dart:io' show Platform;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../lgs.dart' show gunUzun, haftaBasi;
import '../models.dart';
import 'db.dart';
import 'kitap_katalog.dart';
import 'notifications.dart';

/// Koçun mesajından çıkarılan bilgi (henüz kaydedilmemiş).
class KocMesaji {
  KocMesaji(this.tur, this.maddeler, this.metin, {this.eksik = false});

  /// 'analiz' | 'devamsizlik' | 'odev' (uyarı) | 'liste' (grup ödevi) | 'duyuru'
  final String tur;
  final List<String> maddeler;
  final String metin;

  /// Bildirimde yarıda kesilmiş olabilir.
  final bool eksik;
}

/// Kaydedilmiş koç notu.
class KocNotu {
  KocNotu({
    required this.id,
    required this.tur,
    required this.tarih,
    required this.maddeler,
    required this.metin,
    required this.eksik,
    this.surum = 1,
  });

  final int surum;
  final String id;
  final String tur;
  final DateTime tarih;
  final List<String> maddeler;
  final String metin;
  final bool eksik;

  /// Sınıf grubundan gelen not; koç sayfasında gösterilmez.
  bool get gruptan => const ['liste', 'kontrol', 'duyuru'].contains(tur);

  String get turAdi => switch (tur) {
        'devamsizlik' => 'Devamsızlık',
        'odev' => 'Ödev uyarısı',
        'liste' => 'Grup ödevi',
        'kontrol' => 'Ödev kontrolü',
        'plan' => 'Haftalık plan',
        'duyuru' => 'Grup duyurusu',
        _ => 'Haftalık analiz',
      };

  /// Notun ait olduğu haftanın Pazartesi günü.
  DateTime get hafta => kocHaftasi(tur, tarih);

  factory KocNotu.fromDoc(DocumentSnapshot<Map<String, dynamic>> d) {
    final m = d.data() ?? const <String, dynamic>{};
    final t = m['tarih'];
    final l = m['maddeler'];
    return KocNotu(
      id: d.id,
      tur: '${m['tur'] ?? 'analiz'}',
      tarih: t is Timestamp ? t.toDate() : DateTime.now(),
      maddeler: l is List ? l.map((e) => '$e').toList() : const [],
      metin: '${m['metin'] ?? ''}',
      eksik: m['eksik'] == true,
      surum: m['surum'] is num ? (m['surum'] as num).toInt() : 1,
    );
  }
}

String _katla(String s) => KitapKatalog.kelimelereAyir(
        s.replaceAll('Â', 'A').replaceAll('Î', 'İ').replaceAll('Û', 'U'))
    .join(' ');

/// BÜYÜK HARFLİ cümleyi okunur hâle getirir.
String cumleDuzeni(String s) {
  final k = s
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim()
      .replaceAll('I', 'ı')
      .replaceAll('İ', 'i')
      .toLowerCase();
  return k.replaceAllMapped(RegExp(r'(^|[.!?]\s+)([a-zçğıöşü])'), (m) {
    final h = m.group(2)!;
    return '${m.group(1)}${h == 'i' ? 'İ' : h.toUpperCase()}';
  });
}

final _renkliKutu = RegExp('[\u{1F7E0}-\u{1F7EB}\u{1F534}\u{1F535}\u{1F6D1}]', unicode: true);

/// Koçun WhatsApp mesajını çözer; koçluk mesajı değilse null.
KocMesaji? kocMesajiCoz(String ham) {
  final metin = ham.trim();
  final k = _katla(metin);
  final gore = RegExp(r'SONUCUNA\s+G[ÖO]RE\s*:?', caseSensitive: false).firstMatch(metin);
  if (gore != null && k.contains('analiz')) {
    if (k.contains('katilim saglamamistir')) {
      return KocMesaji('devamsizlik', ['Eğitim koçluğu dersine katılmadı.'], metin);
    }
    // Mesajlar renkli kutularla biter; bitmiyorsa sonu kesilmiştir.
    final sonHal = metin.replaceAll(RegExp(r'[\s\uFE0F]+$'), '');
    final kesik = !RegExp('(?:[\u{1F7E0}-\u{1F7EB}])\$', unicode: true).hasMatch(sonHal);
    final govde = metin.substring(gore.end).replaceAll(_renkliKutu, ' ');
    final maddeler = <String>[];
    final parcalar = RegExp(r'(?:^|\n)\s*\d{1,2}\s*[-–.)]\s*').allMatches(govde).toList();
    for (var i = 0; i < parcalar.length; i++) {
      final son = i + 1 < parcalar.length ? parcalar[i + 1].start : govde.length;
      final m = cumleDuzeni(govde.substring(parcalar[i].end, son));
      if (m.isNotEmpty) maddeler.add(m);
    }
    if (parcalar.isEmpty) {
      final m = cumleDuzeni(govde);
      if (m.isNotEmpty) maddeler.add(m);
    }
    if (maddeler.isEmpty && !kesik) return null;
    return KocMesaji('analiz', maddeler, metin, eksik: kesik);
  }
  if (k.contains('katilmamistir')) {
    return KocMesaji('devamsizlik',
        [
          k.contains('kamp')
              ? 'Kamp programına katılmadı.'
              : (k.contains('deneme sinavina')
                  ? 'Deneme sınavına katılmadı.'
                  : 'Derslere katılmadı.')
        ], metin);
  }
  if (k.contains('eksik') &&
      (k.startsWith('odevi') || (k.contains('odevi') && k.contains('odev kontrol')))) {
    return KocMesaji('odev', ['Ödevlerinde sürekli eksik olduğu bildirildi.'], metin);
  }
  return planMesajiCoz(metin);
}

/// Ödev listesi ve plan Pazar günü gelirse sonraki haftaya aittir.
DateTime kocHaftasi(String tur, DateTime t) {
  final h = haftaBasi(t);
  return (tur == 'liste' || tur == 'plan') && t.weekday == DateTime.sunday
      ? DateTime(h.year, h.month, h.day + 7)
      : h;
}

/// Gün gün yazılmış haftalık plan ("PAZARTESİ ... SALI ..."); en az üç gün
/// başlığı yoksa plan sayılmaz.
KocMesaji? planMesajiCoz(String ham) {
  final gunler = <(String, List<String>)>[];
  for (final s in ham.split('\n')) {
    final t = s.replaceAll(_simge, ' ').replaceAll(RegExp(r'\s+'), ' ').trim();
    if (t.isEmpty) continue;
    final ilk = _katla(t).split(' ').first;
    final g = gunUzun.indexWhere((x) => _katla(x) == ilk);
    if (g >= 0) {
      final kalan =
          t.replaceFirst(RegExp(r'^\S*?[A-Za-zÇĞİÖŞÜçğıöşü]+\s*(?:G[ÜüUu]N[ÜüUu])?\s*[:–-]*\s*'), '');
      gunler.add((gunUzun[g], [if (kalan.isNotEmpty) kalan]));
    } else if (gunler.isNotEmpty && (gunler.last.$2.isEmpty || gunler.last.$2.last != t)) {
      gunler.last.$2.add(t);
    }
  }
  if (gunler.map((g) => g.$1).toSet().length < 3) return null;
  final maddeler = [
    for (final (g, l) in gunler)
      if (l.isNotEmpty) '$g: ${cumleDuzeni(l.join(' '))}',
  ];
  return maddeler.isEmpty ? null : KocMesaji('plan', maddeler, ham.trim());
}

final _simge = RegExp('[\u{1F000}-\u{1FAFF}\u2300-\u23FF\u2600-\u27BF\u2B00-\u2BFF\u203C\u2049\uFE0F\u20E3\u200D]',
    unicode: true);

const _dersAnahtar = <(String, String)>[
  ('turkce', 'Türkçe'),
  ('paragraf', 'Paragraf'),
  ('matematik', 'Matematik'),
  ('fen ', 'Fen Bilimleri'),
  ('inkilap', 'T.C. İnkılap Tarihi'),
  ('t c inkilap', 'T.C. İnkılap Tarihi'),
  ('sosyal', 'Sosyal Bilgiler'),
  ('ingilizce', 'İngilizce'),
  ('din kultur', 'Din Kültürü'),
  ('din ', 'Din Kültürü'),
];

/// Satır başındaki ders adı ("3- FEN BİLİMLERİ:").
final _dersBasligi = RegExp(
    r'^\s*(?:\d{1,2}\s*[-–.)]\s*)?(?:T\.?\s*C\.?\s*)?'
    r'(?:T[ÜU]RK[ÇC]E|PARAGRAF|MATEMAT[İI]K|FEN(?:\s+B[İI]L[İI]MLER[İI])?|[İI]NG[İI]L[İI]ZCE|'
    r'[İI]NK[ILİ]+[AÂ]P(?:\s+TAR[İI]H[İI])?|SOSYAL(?:\s+B[İI]LG[İI]LER)?|'
    r'D[İI]N(?:\s+K[ÜU]LT[ÜU]R[ÜU])?(?:\s+VE\s+AHLAK(?:\s+B[İI]LG[İI]S[İI])?)?)'
    r'(?:\s+DERS[İI])?\s*[:–-]?\s*',
    caseSensitive: false);

String? _satirDersi(String satir) {
  final k = '${_katla(satir.replaceFirst(RegExp(r'^\s*\d{1,2}\s*[-–.)]\s*'), ''))} ';
  for (final (a, ad) in _dersAnahtar) {
    if (k.startsWith(a)) return ad;
  }
  return null;
}

/// Art arda yinelenen satır ve satır öbeklerini teke indirir
/// ("MUTLAKA MUTLAKA MUTLAKA", "SORU / BANKALARINI / TAMAMLA" x3).
List<String> tekrarsiz(List<String> l) {
  final out = [...l];
  for (var n = 1; n <= 6; n++) {
    var i = 0;
    while (i + 2 * n <= out.length) {
      var ayni = true;
      for (var j = 0; j < n && ayni; j++) {
        ayni = out[i + j] == out[i + n + j];
      }
      if (ayni) {
        out.removeRange(i + n, i + 2 * n);
      } else {
        i++;
      }
    }
  }
  return out;
}

/// Koç sayfasından ya da gruptan gelen ödevlerin açıklaması (tanımak için).
const kocOdevAciklama = 'Koç sayfasından eklendi';

const grupOdevAciklama = 'WhatsApp grubundan eklendi';

/// Gruptan gelen ödev mi? (Eski sürüm bunları da koç açıklamasıyla ekliyordu.)
bool grupOdeviMi(String baslik, String aciklama) =>
    aciklama.startsWith(grupOdevAciklama) ||
    (aciklama.startsWith(kocOdevAciklama) &&
        _dersAnahtar.any((d) => baslik.startsWith('${d.$2}: ')));

String kocOdevBasligi(String m) => m.length > 190 ? '${m.substring(0, 187)}...' : m;

String kocOdevMetni(String m, {bool grup = false}) {
  final a = grup ? grupOdevAciklama : kocOdevAciklama;
  return m.length <= 190 ? a : '$a\n\n${m.length > 1900 ? m.substring(0, 1900) : m}';
}

const _dersKalibi = r'(turkce|paragraf|matematik|fen(?: bilimleri| bilgisi)?|'
    r'inkilap(?: tarihi)?(?: ve ataturkculuk)?|sosyal(?: bilgiler)?|ingilizce|'
    r'din(?: kulturu)?(?: ve ahlak(?: bilgisi)?)?)';

/// "8-B SINIFI TÜRKÇE ÖDEVİ: ..." başlığı (katlanmış metinde).
final _odevBasligi = RegExp(
    r'^(?:[a-z] )?(?:\d{1,2} ?[a-z] )?(?:sinif[a-z]* )?(?:\d{1,2} ?[a-z] )?(?:sinif[a-z]* )?'
    r'(?:haftalik )?(?:t ?c )?' +
        _dersKalibi +
        r' (?:dersi? )?(?:haftalik )?odev[a-z]*(?! kontrol)\b');

/// Listedeki öğrenci başı: "3- AD SOYAD" ("1-15" sayfa aralığı sayılmaz).
final _listeBasi = RegExp(
    // "7-A SINIFI" gibi tek harfli şube adı liste maddesi değildir
    r'(?:^|\s)\d{1,2}\s*[-–.)]\s*(?![A-Za-z](?:[^A-Za-zÇĞİÖŞÜçğıöşü]|$))(?=[A-Za-zÇĞİÖŞÜçğıöşü])');

String? _icindekiDers(String katli) {
  final m = RegExp('\\b$_dersKalibi\\b').firstMatch(katli);
  return m == null ? null : _satirDersi(m.group(1)!);
}

/// Ödev kontrol listesinden yalnızca [ad] öğrencisinin sonucunu alır; diğer
/// öğrencilerin adları hiçbir yere yazılmaz.
KocMesaji? _kontrolCoz(String metin, String ad) {
  final duz = metin.replaceAll(RegExp(r'\s+'), ' ').trim();
  final m = _listeBasi.allMatches(duz).toList();
  final satirlar = m.length >= 3
      ? [
          for (var i = 0; i < m.length; i++)
            duz.substring(m[i].end, i + 1 < m.length ? m[i + 1].start : duz.length),
        ]
      : metin.split('\n');
  final baslik = _katla(m.length >= 3 ? duz.substring(0, m.first.start) : metin.split('\n').take(6).join(' '));
  final aranan = _katla(ad);
  if (aranan.isEmpty) return null;
  for (final s in satirlar) {
    final k = _katla(s);
    if (!' $k '.contains(' $aranan ')) continue;
    // Addan sonrası: "YAPTI", "EKSİK", "KİTAP YOK" ya da işaret
    final kelime = s.replaceAll(_simge, ' ').trim().split(RegExp(r'\s+'));
    var kalan = <String>[];
    for (var i = 0; i < kelime.length; i++) {
      if (_katla(kelime.take(i + 1).join(' ')).endsWith(aranan)) {
        kalan = kelime.skip(i + 1).toList();
        break;
      }
    }
    var sonuc = cumleDuzeni(kalan.join(' ').replaceFirst(RegExp(r'^[\s:;,–-]+'), ''));
    if (sonuc.isEmpty) {
      if (RegExp('[\u2705\u2714]').hasMatch(s)) sonuc = 'Yaptı';
      if (RegExp('[\u274C\u2716]').hasMatch(s)) sonuc = 'Yapmadı';
    }
    if (sonuc.isEmpty) return null;
    if (sonuc.length > 80) sonuc = sonuc.substring(0, 80);
    final madde = '${_icindekiDers(baslik) ?? 'Ödev'}: $sonuc';
    return KocMesaji('kontrol', [madde], madde);
  }
  return null;
}

/// Sınıf grubu mesajı:
/// - 'liste': ders ödevi ("8-B TÜRKÇE ÖDEVİ: ...")
/// - 'kontrol': ödev kontrol listesinde [ad] öğrencisinin sonucu
/// - 'duyuru': hatırlatma ve diğerleri (ödev sayılmaz)
KocMesaji? grupMesajiCoz(String ham, {String ad = ''}) {
  final metin = ham.trim();
  final k = _katla(metin);
  if (k.length < 12 || k.contains('medya dahil edilmedi')) return null;

  final kisiListesi = _listeBasi.allMatches(metin.replaceAll(RegExp(r'\s+'), ' ')).length;
  final durum =
      RegExp(r'\b(yapti|yapmadi|eksik|gelmedi|kitap yok|yarim|getirmedi)\b').allMatches(k).length;
  if (k.contains('kontrol') && durum >= 3 && kisiListesi >= 3 ||
      kisiListesi >= 5 && durum >= kisiListesi ~/ 2) {
    return _kontrolCoz(metin, ad);
  }
  final sonHal = metin.replaceAll(RegExp(r'[\s\uFE0F]+$'), '');
  final kutulu = RegExp('^[\u{1F7E0}-\u{1F7EB}]{4}', unicode: true).hasMatch(metin);
  final kesik = kutulu && !RegExp('[\u{1F7E0}-\u{1F7EB}]\$', unicode: true).hasMatch(sonHal);
  final satirlar = tekrarsiz([
    for (final s in metin.split('\n'))
      if (s.replaceAll(_simge, ' ').trim().isNotEmpty)
        s.replaceAll(_simge, ' ').replaceAll(RegExp(r'\s+'), ' ').trim(),
  ]);
  if (satirlar.isEmpty) return null;
  final duz = satirlar.join(' ');

  // Tek dersin ödevi
  final b = _odevBasligi.firstMatch(_katla(duz));
  if (b != null) {
    final ders = _satirDersi(b.group(1)!)!;
    final o = RegExp(r'[ÖöOo][Dd][Ee][Vv][A-Za-zÇĞİÖŞÜçğıöşü]*\s*[:;.–-]*\s*').firstMatch(duz);
    final icerik = o == null ? '' : cumleDuzeni(duz.substring(o.end));
    // "FEN BİLİMLERİ ÖDEVLERİ :" yalnızca bölüm başlığıdır, ödev değildir
    if (icerik.isEmpty) return null;
    return KocMesaji('liste', ['$ders: $icerik'], metin, eksik: kesik);
  }

  // Tek mesajda birkaç dersin ödevi
  final bolumler = <(List<String>, List<String>)>[];
  for (final s in satirlar) {
    final d = _satirDersi(s);
    if (d == null) {
      if (bolumler.isNotEmpty) bolumler.last.$2.add(s);
      continue;
    }
    final kalan = s.replaceFirst(_dersBasligi, '').trim();
    if (kalan.isEmpty && bolumler.isNotEmpty && bolumler.last.$2.isEmpty) {
      if (!bolumler.last.$1.contains(d)) bolumler.last.$1.add(d);
    } else {
      bolumler.add(([d], [if (kalan.isNotEmpty) kalan]));
    }
  }
  bolumler.removeWhere((x) => x.$2.isEmpty);
  final hatirlatma =
      RegExp(r'\b(hatirlat|unutma|tamamla|eksik|kontrol|getirsin|getirelim|cozmedig)').hasMatch(k);
  if (RegExp(r'\bodev').hasMatch(k) &&
      !hatirlatma &&
      bolumler.expand((x) => x.$1).toSet().length > 1) {
    return KocMesaji(
        'liste',
        [
          for (final (dersler, l) in bolumler)
            for (final d in dersler) '$d: ${cumleDuzeni(l.join(' '))}',
        ],
        metin,
        eksik: kesik);
  }
  // Kişi listesi olabilecek uzun numaralı mesajlar saklanmaz
  if (kisiListesi >= 5) return null;
  return KocMesaji('duyuru', [cumleDuzeni(duz)], metin, eksik: kesik);
}

final _satirBasi = RegExp(
    r'^[\u200e\u200f]*\[?(\d{1,2})[./](\d{1,2})(?:[./](\d{2,4}))?,?\s+(\d{1,2}):(\d{2})(?::\d{2})?\]?\s*(?:[-–]\s*)?',
    multiLine: true);

/// Dışa aktarılmış sohbeti ya da topluca kopyalanmış mesajları ayırır.
/// Böyle bir düzen yoksa boş liste döner.
List<(DateTime, String)> sohbetAyir(String metin, {DateTime? simdi}) {
  final n = simdi ?? DateTime.now();
  final m = _satirBasi.allMatches(metin).toList();
  final out = <(DateTime, String)>[];
  for (var i = 0; i < m.length; i++) {
    final son = i + 1 < m.length ? m[i + 1].start : metin.length;
    final govde = metin.substring(m[i].end, son);
    final ad = RegExp(r'^[^:\n]{1,60}:\s?').firstMatch(govde);
    if (ad == null) continue;
    int s(int g) => int.parse(m[i].group(g)!);
    var yil = m[i].group(3) == null ? n.year : s(3);
    if (yil < 100) yil += 2000;
    var t = DateTime(yil, s(2), s(1), s(4), s(5));
    if (m[i].group(3) == null && t.isAfter(n.add(const Duration(days: 1)))) {
      t = DateTime(yil - 1, s(2), s(1), s(4), s(5));
    }
    out.add((t, govde.substring(ad.end)));
  }
  return out;
}

class KocDb {
  KocDb._();

  static CollectionReference<Map<String, dynamic>> _sub(String sid) =>
      FirebaseFirestore.instance.collection('students').doc(sid).collection('kocNotlari');

  static Stream<List<KocNotu>> notlar(String sid) => _sub(sid)
      .orderBy('tarih', descending: true)
      .limit(200)
      .snapshots()
      .map((s) => s.docs.map(KocNotu.fromDoc).toList());

  /// Aynı günün aynı tür notu tek kayıttır; yarım kalmış not tam metinle
  /// değiştirilir. Yeni bilgi eklendiyse true döner.
  static Future<bool> kaydet(
      String sid, AppUser me, KocMesaji m, DateTime tarih, String kaynak) async {
    String iki(int n) => n.toString().padLeft(2, '0');
    // Grupta aynı gün birçok mesaj olabilir: başlangıç metniyle ayırt edilir.
    final grup = const ['liste', 'duyuru', 'kontrol'].contains(m.tur);
    final bas = _katla(m.metin);
    final ek = grup
        ? 'grup-${Bildirim.kimlik(bas.length > 200 ? bas.substring(0, 200) : bas).toRadixString(16)}'
        : m.tur;
    final ref = _sub(sid).doc('${tarih.year}${iki(tarih.month)}${iki(tarih.day)}-$ek');
    final veri = <String, dynamic>{
      'tur': m.tur,
      'tarih': Timestamp.fromDate(tarih),
      'maddeler': m.maddeler,
      'metin': m.metin.length > 8000 ? m.metin.substring(0, 8000) : m.metin,
      'eksik': m.eksik,
      'kaynak': kaynak,
      'surum': 2,
    };
    final d = await ref.get();
    if (!d.exists) {
      await ref.set({...veri, 'createdBy': me.uid, 'createdAt': Timestamp.now()});
      return true;
    }
    final eski = KocNotu.fromDoc(d);
    if (!eski.eksik || (m.eksik && m.metin.length <= eski.metin.length)) return false;
    await ref.update({...veri, 'updatedAt': Timestamp.now()});
    return true;
  }

  static Future<void> yenile(String sid, KocNotu n, KocMesaji? m) => m == null
      ? _sub(sid).doc(n.id).delete()
      : _sub(sid).doc(n.id).update({
          'tur': m.tur,
          'maddeler': m.maddeler,
          'metin': m.metin.length > 8000 ? m.metin.substring(0, 8000) : m.metin,
          'surum': 2,
          'updatedAt': Timestamp.now(),
        });
}

/// "Fen Bilimleri: Yaptı" -> (ders, sonuç)
(String, String) kontrolAyir(String madde) {
  final i = madde.indexOf(': ');
  return i < 0 ? ('Ödev', madde) : (madde.substring(0, i), madde.substring(i + 2));
}

bool kontrolTamamMi(String sonuc) {
  final ilk = _katla(sonuc).split(' ').first;
  return ilk == 'yapti' || ilk == 'tam' || ilk == 'tamam';
}

/// Ders ders (ders, yapılan, toplam); eksiği en çok olan ders önce.
List<(String, int, int)> kontrolOzeti(Iterable<String> maddeler) {
  final m = <String, (int, int)>{};
  for (final x in maddeler) {
    final (ders, sonuc) = kontrolAyir(x);
    final (y, t) = m[ders] ?? (0, 0);
    m[ders] = (y + (kontrolTamamMi(sonuc) ? 1 : 0), t + 1);
  }
  return [for (final e in m.entries) (e.key, e.value.$1, e.value.$2)]
    ..sort((a, b) {
      final f = (b.$3 - b.$2).compareTo(a.$3 - a.$2);
      return f != 0 ? f : a.$1.compareTo(b.$1);
    });
}

/// WhatsApp bildirimlerinden yakalanan ve paylaşılan koç mesajlarını işler.
class KocAktarici {
  KocAktarici._();

  static const _kanal = MethodChannel('egitim_takip/koc');
  static bool _calisiyor = false;

  static bool get destekleniyor => !kIsWeb && Platform.isAndroid;

  /// WhatsApp bildirimi okuma yalnızca veli sürümünde vardır (hassas izin).
  static bool get okumaVar => destekleniyor && !const bool.fromEnvironment('OGRENCI');

  static Future<T?> _cagir<T>(String ad, [Object? arg]) async {
    if (!destekleniyor) return null;
    try {
      return await _kanal.invokeMethod<T>(ad, arg);
    } catch (e) {
      debugPrint('Koç kanalı ($ad): $e');
      return null;
    }
  }

  static Future<bool> izinVar() async => await _cagir<bool>('izinVar') ?? false;
  static Future<void> izinAc() => _cagir<bool>('izinAc');
  static Future<void> uygulamaBilgisi() => _cagir<bool>('uygulamaBilgisi');
  static Future<void> ekranAcik(bool acik) => _cagir<bool>('ekranAcik', {'acik': acik});
  static Future<String?> paylasilan() => _cagir<String>('paylasilan');

  /// (gönderen adı, grup adı, öğrenci kimliği)
  static Future<(String, String, String)> ayar() async {
    final m = await _cagir<Map<dynamic, dynamic>>('ayar');
    return ('${m?['gonderen'] ?? ''}', '${m?['grup'] ?? ''}', '${m?['ogrenci'] ?? ''}');
  }

  static Future<void> ayarla(String gonderen, String grup, String sid) =>
      _cagir<bool>('ayarla', {'gonderen': gonderen, 'grup': grup, 'ogrenci': sid});

  /// Mesajda adı geçen öğrenci: önce tam ad, sonra yalnızca ilk ad.
  static Student? ogrenciBul(List<Student> l, String metin, String varsayilan) {
    final k = KitapKatalog.kelimelereAyir(metin).toSet();
    for (final o in l) {
      final ad = KitapKatalog.kelimelereAyir(o.name);
      if (ad.isNotEmpty && ad.every(k.contains)) return o;
    }
    for (final o in l) {
      final ad = KitapKatalog.kelimelereAyir(o.name);
      if (ad.isNotEmpty && k.contains(ad.first)) return o;
    }
    for (final o in l) {
      if (o.id == varsayilan) return o;
    }
    return null;
  }

  /// Grup ödevlerini Ödevler bölümüne ekler. Geçmiş haftaların ödevi ve aynı
  /// haftada zaten ekli olanlar atlanır. Eklenen sayısını döndürür.
  static Future<int> odevlereEkle(String sid, AppUser me, KocMesaji m, DateTime tarih) async {
    if (m.tur != 'liste') return 0;
    final h = kocHaftasi(m.tur, tarih);
    if (h.isBefore(haftaBasi(DateTime.now()))) return 0;
    final sonGun = DateTime(h.year, h.month, h.day + 6);
    final varolan = <String>{
      for (final o in await Db.homeworks(sid).first)
        if (o.dueDate != null && haftaBasi(o.dueDate!) == h) o.title,
    };
    var n = 0;
    for (final (i, x) in m.maddeler.indexed) {
      // Kesilen mesajın son maddesi yarım olabilir, tam metin gelince eklenir
      if (m.eksik && i == m.maddeler.length - 1) continue;
      final baslik = kocOdevBasligi(x);
      if (!varolan.add(baslik)) continue;
      final ders = x.split(':').first;
      await Db.addHomework(sid, me,
          title: baslik,
          subject: ders == 'Paragraf' ? 'Türkçe' : ders,
          description: kocOdevMetni(x, grup: true),
          dueDate: sonGun);
      n++;
    }
    return n;
  }

  static final _bosOdev = RegExp(
      r'^[^:]+: (?:ödev[a-zçğıöşü]*\s*:?\s*|Ödev grupta ayrıca gönderilmiş.*)$',
      caseSensitive: false);
  static final _yenilenen = <String>{};

  /// Eski sürümün yanlış ayırdığı grup mesajlarını yeniden işler: hatırlatmalar
  /// ödevden çıkar, kontrol listelerinde yalnızca bu öğrenci kalır.
  static Future<void> yenidenIsle(Student o, AppUser me) async {
    if (!_yenilenen.add(o.id)) return;
    try {
      for (final n in await KocDb.notlar(o.id).first) {
        if (n.tur == 'duyuru') {
          await KocDb.yenile(o.id, n, null);
          continue;
        }
        if (n.tur == 'liste' && n.maddeler.every(_bosOdev.hasMatch)) {
          await KocDb.yenile(o.id, n, null);
          continue;
        }
        final eskiPlan = n.tur == 'plan' && n.id.contains('-grup-');
        if (n.surum >= 2 || (n.tur != 'liste' && !eskiPlan)) continue;
        var m = grupMesajiCoz(n.metin, ad: o.name);
        if (m?.tur == 'duyuru') m = null;
        await KocDb.yenile(o.id, n, m);
        if (m != null) {
          await odevlereEkle(o.id, me,
              KocMesaji(m.tur, m.maddeler, m.metin, eksik: n.eksik), n.tarih);
        }
      }
      // Bölüm başlığından yanlışlıkla eklenmiş ödevler
      for (final h in await Db.homeworks(o.id).first) {
        if (grupOdeviMi(h.title, h.description) && _bosOdev.hasMatch(h.title)) {
          await Db.deleteDoc(o.id, 'homeworks', h.id);
        }
      }
    } catch (e) {
      _yenilenen.remove(o.id);
      debugPrint('Koç notları yenilenemedi: $e');
    }
  }

  /// Bildirimlerden yakalanan mesajları işler; eklenenleri döndürür.
  static Future<List<String>> tara(AppUser me) async {
    if (!okumaVar || _calisiyor) return const [];
    _calisiyor = true;
    final eklenen = <String>[];
    try {
      final ham = await _cagir<List<dynamic>>('al') ?? const [];
      if (ham.isEmpty) return const [];
      final (_, _, sid) = await ayar();
      final ogrenciler = await Db.myStudents(me).first;
      final biten = <String>[];
      for (final x in ham) {
        if (x is! Map) continue;
        final metin = '${x['metin'] ?? ''}';
        final zaman = x['tarih'];
        final grup = x['grup'] == true;
        final o = ogrenciBul(ogrenciler, grup ? '' : metin, sid);
        final m = grup ? grupMesajiCoz(metin, ad: o?.name ?? '') : kocMesajiCoz(metin);
        if (m != null && o != null && m.tur != 'duyuru') {
          final t = zaman is num
              ? DateTime.fromMillisecondsSinceEpoch(zaman.toInt())
              : DateTime.now();
          if (await KocDb.kaydet(o.id, me, m, t, 'whatsapp')) {
            await odevlereEkle(o.id, me, m, t);
            final yazi = '${o.name}: ${m.maddeler.isEmpty ? 'yeni koç mesajı' : m.maddeler.first}';
            eklenen.add(yazi);
            await Bildirim.goster(Bildirim.kimlik('koc/${x['id']}'),
                grup ? 'Sınıf grubundan' : 'Koçtan yeni not', yazi);
          }
        }
        biten.add('${x['id']}');
      }
      await _cagir<bool>('sil', {'idler': biten});
    } catch (e) {
      debugPrint('Koç mesajları işlenemedi: $e'); // kuyruk durur, sonra yeniden denenir
    } finally {
      _calisiyor = false;
    }
    return eklenen;
  }

  /// Yapıştırılan ya da paylaşılan metni kaydeder: (bulunan, eklenen).
  static Future<(int, int)> metinEkle(
      AppUser me, String sid, String metin, DateTime tarih,
      {bool grup = false, String ad = ''}) async {
    var parcalar = sohbetAyir(metin);
    if (grup) {
      // Grup geçmişi uzun olabilir: son 30 gün yeter
      final sinir = DateTime.now().subtract(const Duration(days: 30));
      final hepsi = parcalar.isNotEmpty;
      parcalar = parcalar.where((p) => p.$1.isAfter(sinir)).toList();
      if (hepsi && parcalar.isEmpty) return (0, 0);
    }
    final l = parcalar.isEmpty ? [(tarih, metin)] : parcalar;
    var bulunan = 0, eklenen = 0;
    for (final (t, m) in l) {
      final c = grup ? grupMesajiCoz(m, ad: ad) : kocMesajiCoz(m);
      if (c == null || c.tur == 'duyuru') continue; // hatırlatma ve duyurular alınmaz
      bulunan++;
      // Elle eklenen tam metindir; kutusu kopyalanmamış olsa da eksik sayma.
      final k = c.metin.contains('Devamını okuyun') || c.metin.trimRight().endsWith('...');
      final tam = KocMesaji(c.tur, c.maddeler, c.metin, eksik: k);
      if (await KocDb.kaydet(sid, me, tam, t, 'elle')) {
        eklenen++;
        await odevlereEkle(sid, me, tam, t);
      }
    }
    return (bulunan, eklenen);
  }
}
