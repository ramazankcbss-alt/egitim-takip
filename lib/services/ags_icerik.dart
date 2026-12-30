import 'dart:convert';
import 'dart:math';

import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;

/// AGS + PDR ÖABT hazırlık içeriği: uygulamaya gömülü özgün konu özetleri ve
/// soru bankası (assets/ags_icerik.json) ile depodan her gün yayımlanan yeni
/// denemeler (icerik/ags/...). Sorular özgündür; ÖSYM sorusu kopyalanmaz.
class AgsKonu {
  const AgsKonu(this.ad, this.ozet, [this.anlatimlar = const []]);

  /// Konunun ders anlatımlarının kimlikleri.
  final List<String> anlatimlar;
  final String ad;
  final String ozet;
}

class AgsDers {
  const AgsDers({
    required this.id,
    required this.test,
    required this.sinav,
    required this.ad,
    required this.konular,
    this.takip = '',
  });

  /// Soru takibindeki ders adı (AÖF derslerinde).
  final String takip;
  final String id; // sozel, sayisal, tarih, cografya, egitim, mevzuat, pdr
  final String test; // ÖSYM test kimliği (osym.dart)
  final String sinav; // AGS | OABT | ALES | KPSS | AOF
  final String ad;
  final List<AgsKonu> konular;
}

/// Okunan ve dinlenen ders anlatımı. Metin satır satırdır: "## " başlık,
/// "- " madde, "> " çözümlü örnek, ötekiler düz paragraf.
class DersAnlatimi {
  const DersAnlatimi(this.id, this.ad, this.metin);
  final String id;
  final String ad;
  final String metin;
}

/// Bir dersteki anlatım: hangi ders ve konudan açıldığı bilinir.
class DersKonusu {
  const DersKonusu(this.ders, this.konu, this.anlatim);
  final AgsDers ders;
  final AgsKonu konu;
  final DersAnlatimi anlatim;

  String get _onek {
    final i = konu.ad.indexOf(': ');
    return i > 0 ? konu.ad.substring(0, i) : '';
  }

  /// Plan ve soru takibindeki ders adı ("Matematik", "Anayasa Hukuku (AÖF)").
  String get dersAdi => ders.takip.isNotEmpty ? ders.takip : _onek;

  /// Plan ve soru takibindeki konu adı (ders öneki olmadan).
  String get konuAdi => _onek.isEmpty ? konu.ad : konu.ad.substring(_onek.length + 2);
}

class AgsSoru {
  const AgsSoru({
    required this.id,
    required this.ders,
    required this.konu,
    required this.soru,
    required this.secenekler,
    required this.cevap,
    required this.aciklama,
    this.anlatim = '',
  });

  /// Bağlı olduğu ders anlatımı; boşsa konunun bütün anlatımlarına aittir.
  final String anlatim;
  final String id;
  final String ders;
  final String konu;
  final String soru;
  final List<String> secenekler;
  final int cevap;
  final String aciklama;

  static AgsSoru? oku(dynamic m) {
    if (m is! Map) return null;
    final s = m['secenekler'];
    final c = m['cevap'];
    if (s is! List || s.length < 2 || c is! num) return null;
    final secenekler = s.map((e) => e.toString()).toList();
    if (c < 0 || c >= secenekler.length) return null;
    return AgsSoru(
      id: '${m['id'] ?? ''}',
      ders: '${m['ders'] ?? ''}',
      konu: '${m['konu'] ?? ''}',
      soru: '${m['soru'] ?? ''}',
      secenekler: secenekler,
      cevap: c.toInt(),
      aciklama: '${m['aciklama'] ?? ''}',
      anlatim: '${m['anlatim'] ?? ''}',
    );
  }
}

class AgsDeneme {
  const AgsDeneme({required this.tarih, required this.ad, required this.sorular, this.cevrimdisi = false});
  final String tarih; // YYYY-MM-DD
  final String ad;
  final List<AgsSoru> sorular;
  final bool cevrimdisi;

  /// Sonuç kaydında kullanılan ad; çözülüp çözülmediği buna göre anlaşılır.
  String get kayitAdi => 'Günlük deneme $tarih';
}

class AgsDenemeBilgi {
  const AgsDenemeBilgi(this.tarih, this.dosya, this.soru);
  final String tarih;
  final String dosya;
  final int soru;
}

/// Uygulamaya gömülü, soruları sabit deneme.
class HazirDeneme {
  const HazirDeneme(this.id, this.sinav, this.ad, this.sorular);
  final String id;
  final String sinav; // ALES | KPSS | AOF
  final String ad;
  final List<AgsSoru> sorular;

  /// Gerçek sınavın soru başına düşen süresiyle (dakika); AÖF testleri süresizdir.
  int get dakika => switch (sinav) {
        'ALES' => (sorular.length * 150 / 100).round(),
        'KPSS' => (sorular.length * 130 / 120).round(),
        _ => 0,
      };
}

class AgsIcerik {
  AgsIcerik._(this.dersler, this.sorular,
      [this.denemeler = const [], this.anlatimlar = const {}]);

  final Map<String, DersAnlatimi> anlatimlar;

  /// Dersin anlatımları, çalışma sırasıyla.
  List<DersKonusu> dersKonulari(AgsDers d) => [
        for (final k in d.konular)
          for (final a in k.anlatimlar)
            if (anlatimlar[a] case final x?) DersKonusu(d, k, x),
      ];

  /// Anlatımın testi.
  List<AgsSoru> konuSorulari(DersKonusu k) => [
        for (final s in sorular)
          if (s.ders == k.ders.id &&
              s.konu == k.konu.ad &&
              (s.anlatim.isEmpty || s.anlatim == k.anlatim.id))
            s,
      ];

  /// Plandaki ders ve konunun anlatımı; konu bulunmazsa dersin ilk anlatımı.
  DersKonusu? planKonusu(String ders, String konu, Set<String> sinavlar) {
    DersKonusu? ilk;
    for (final d in dersler.where((d) => sinavlar.contains(d.sinav))) {
      for (final k in dersKonulari(d)) {
        if (k.dersAdi != ders) continue;
        if (k.konuAdi == konu) return k;
        ilk ??= k;
      }
    }
    return ilk;
  }

  final List<HazirDeneme> denemeler;

  final List<AgsDers> dersler;
  final List<AgsSoru> sorular;

  static const _kok = 'https://raw.githubusercontent.com/ramazankcbss-alt/egitim-takip/main/icerik/ags/';
  static AgsIcerik? _onbellek;
  static List<AgsDenemeBilgi>? _liste;
  static final _denemeler = <String, AgsDeneme>{};

  AgsDers? ders(String id) {
    for (final d in dersler) {
      if (d.id == id) return d;
    }
    return null;
  }

  List<AgsSoru> dersSorulari(String id) => sorular.where((s) => s.ders == id).toList();

  static Future<AgsIcerik> yukle() async {
    final o = _onbellek;
    if (o != null) return o;
    return _onbellek =
        oku(jsonDecode(await rootBundle.loadString('assets/ags_icerik.json')) as Map);
  }

  static AgsIcerik? _hazirlik;

  /// ALES, KPSS ve AÖF Adalet içeriği.
  static Future<AgsIcerik> hazirlik() async => _hazirlik ??=
      oku(jsonDecode(await rootBundle.loadString('assets/hazirlik_icerik.json')) as Map);

  static AgsIcerik oku(Map m) {
    final dersler = <AgsDers>[
      for (final d in (m['dersler'] as List))
        AgsDers(
          id: '${d['id']}',
          test: '${d['test']}',
          sinav: '${d['sinav']}',
          ad: '${d['ad']}',
          takip: '${d['takip'] ?? ''}',
          konular: [for (final k in (d['konular'] as List)) AgsKonu('${k['ad']}', '${k['ozet']}',
                [for (final a in (k['anlatim'] as List? ?? const [])) '$a'])],
        ),
    ];
    final sorular = [for (final s in (m['sorular'] as List)) AgsSoru.oku(s)].whereType<AgsSoru>().toList();
    final kimlik = {for (final s in sorular) s.id: s};
    return AgsIcerik._(dersler, sorular, [
      for (final d in (m['denemeler'] as List? ?? const []))
        HazirDeneme('${d['id']}', '${d['sinav']}', '${d['ad']}', [
          for (final i in (d['sorular'] as List))
            if (kimlik['$i'] case final s?) s,
        ]),
    ], {
      for (final a in (m['anlatimlar'] as List? ?? const []))
        '${a['id']}': DersAnlatimi('${a['id']}', '${a['ad']}', '${a['metin']}'),
    });
  }

  static Future<dynamic> _getir(String yol) async {
    // Önbelleği atlamak için gün damgası eklenir.
    final g = DateTime.now();
    final r = await http
        .get(Uri.parse('$_kok$yol?g=${g.year}${g.month}${g.day}${g.hour}'))
        .timeout(const Duration(seconds: 12));
    if (r.statusCode != 200) throw Exception('İçerik alınamadı (${r.statusCode})');
    return jsonDecode(utf8.decode(r.bodyBytes));
  }

  /// Yayımlanmış günlük denemeler (yeniden eskiye).
  static Future<List<AgsDenemeBilgi>> denemeListesi({bool yenile = false}) async {
    if (_liste != null && !yenile) return _liste!;
    final m = await _getir('index.json');
    final l = <AgsDenemeBilgi>[
      for (final d in ((m is Map ? m['denemeler'] : null) as List? ?? const []))
        if (d is Map && d['tarih'] != null && d['dosya'] != null)
          AgsDenemeBilgi('${d['tarih']}', '${d['dosya']}', (d['soru'] as num?)?.toInt() ?? 0),
    ]..sort((a, b) => b.tarih.compareTo(a.tarih));
    return _liste = l;
  }

  static Future<AgsDeneme> deneme(AgsDenemeBilgi b) async {
    final o = _denemeler[b.dosya];
    if (o != null) return o;
    final m = await _getir(b.dosya) as Map;
    final d = AgsDeneme(
      tarih: '${m['tarih'] ?? b.tarih}',
      ad: '${m['ad'] ?? 'Günlük deneme'}',
      sorular: [for (final s in (m['sorular'] as List? ?? const [])) AgsSoru.oku(s)].whereType<AgsSoru>().toList(),
    );
    return _denemeler[b.dosya] = d;
  }

  static String bugun() {
    final g = DateTime.now();
    return '${g.year}-${g.month.toString().padLeft(2, '0')}-${g.day.toString().padLeft(2, '0')}';
  }

  /// İnternet yoksa soru bankasından güne göre sabit 20 soruluk deneme.
  AgsDeneme cevrimdisiDeneme(String tarih) {
    final r = Random(tarih.hashCode);
    const dagilim = {'sozel': 3, 'sayisal': 3, 'tarih': 2, 'cografya': 2, 'egitim': 5, 'mevzuat': 2, 'pdr': 3};
    final secilen = <AgsSoru>[];
    for (final e in dagilim.entries) {
      final l = dersSorulari(e.key)..shuffle(r);
      secilen.addAll(l.take(e.value));
    }
    return AgsDeneme(tarih: tarih, ad: 'Soru bankasından deneme', sorular: secilen, cevrimdisi: true);
  }
}
