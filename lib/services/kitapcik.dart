import 'dart:convert';
import 'dart:io';
import 'dart:typed_data' show BytesBuilder;

import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

import 'osym_db.dart' show TestSonucu;

/// ÖSYM'nin kendi sitesinde yayımladığı bir soru kitapçığı. Uygulamada yalnız
/// adresi bulunur; dosya, kullanıcı isteyince ÖSYM'den onun telefonuna iner.
class KitapcikKaydi {
  const KitapcikKaydi(this.id, this.ad, this.sinav, this.yol, this.bolumler,
      [this.anahtarSayfa = 0]);
  final String id;
  final String ad;
  final String sinav; // ALES | KPSS | AGS
  final String yol; // dokuman.osym.gov.tr altındaki yol
  final List<Bolum> bolumler;
  final int anahtarSayfa; // 1'den başlar; 0 = son sayfa

  String get adres => 'https://dokuman.osym.gov.tr/$yol';
}

/// Kitapçıktaki bir test. [test]: ÖSYM sınav tanımındaki test kimliği.
class Bolum {
  const Bolum(this.ad, this.test, this.soru);
  final String ad;
  final String test;
  final int soru;
}

const alesBolumleri = [Bolum('Sayısal', 'sayisal', 50), Bolum('Sözel', 'sozel', 50)];
const alesEskiBolumleri = [
  Bolum('Sayısal-1', 'sayisal', 40),
  Bolum('Sayısal-2', 'sayisal', 40),
  Bolum('Sözel-1', 'sozel', 40),
  Bolum('Sözel-2', 'sozel', 40),
];
const kpssBolumleri = [Bolum('Genel Yetenek', 'gy', 60), Bolum('Genel Kültür', 'gk', 60)];

List<Bolum> varsayilanBolumler(String sinav) => switch (sinav) {
      'ALES' => alesBolumleri,
      'KPSS' => kpssBolumleri,
      _ => const [Bolum('Sorular', '', 80)],
    };

const _a = 'pdfdokuman', _e = 'web/eskidosyalar';

const osymKitapciklari = <KitapcikKaydi>[
  KitapcikKaydi('ales-2021-3', '2021 ALES/3', 'ALES', '$_a/2021/ALES-3/CS/ALES3_sorular.pdf', alesBolumleri, 37),
  KitapcikKaydi('ales-2021-2', '2021 ALES/2', 'ALES', '$_a/2021/ALES-2/CS/ALES2_sorular.pdf', alesBolumleri, 37),
  KitapcikKaydi('ales-2021-1', '2021 ALES/1', 'ALES', '$_a/2021/ALES-1/CS/ALES1_sorular.pdf', alesBolumleri, 36),
  KitapcikKaydi('ales-2020-2', '2020 ALES/2', 'ALES', '$_a/2020/ALES-2/CS/ALES2_sorular.pdf', alesBolumleri, 37),
  KitapcikKaydi('ales-2020-1', '2020 ALES/1', 'ALES', '$_a/2020/ALES-1/CS/ALES1_sorular.pdf', alesBolumleri, 36),
  KitapcikKaydi('ales-2019-3', '2019 ALES/3', 'ALES', '$_a/2019/ALES-3/CS/ALES3_sorular.pdf', alesBolumleri, 36),
  KitapcikKaydi('ales-2019-2', '2019 ALES/2', 'ALES', '$_a/2019/ALES-2/CS/ALES2_sorular.pdf', alesBolumleri, 36),
  KitapcikKaydi('ales-2019-1', '2019 ALES/1', 'ALES', '$_a/2019/ALES-1/CS/ALES1_sorular.pdf', alesBolumleri, 36),
  KitapcikKaydi('ales-2018-3', '2018 ALES/3', 'ALES', '$_a/2018/ALES-3/ALES3-12112019.pdf', alesBolumleri, 37),
  KitapcikKaydi('ales-2018-2', '2018 ALES/2', 'ALES', '$_a/2018/ALES-2/ALES2-12112019.pdf', alesBolumleri, 36),
  KitapcikKaydi('ales-2018-i', '2018 ALES İlkbahar', 'ALES', '$_a/2018/ALESILKBAHAR/CS/ALESILKBAHAR24072018.pdf', alesBolumleri, 35),
  KitapcikKaydi('ales-2017-s', '2017 ALES Sonbahar', 'ALES', '$_a/2017/ALESSONBAHAR/2017_ALES_Sonbahar_Soru_Kitapciklari.pdf', alesBolumleri, 34),
  KitapcikKaydi('ales-2017-i', '2017 ALES İlkbahar', 'ALES', '$_a/2017/ALESILKBAHAR/2017_ALES_Ilkbahar_Soru_Kitapciklari.pdf', alesEskiBolumleri, 51),
  KitapcikKaydi('ales-2016-s', '2016 ALES Sonbahar', 'ALES', '$_a/2016/ALESSONBAHAR/2016_ALES_Sonbahar_Soru_Kitapciklari.pdf', alesEskiBolumleri, 53),
  KitapcikKaydi('ales-2016-i', '2016 ALES İlkbahar', 'ALES', '$_a/2016/ALESILKBAHAR/2016_ALES_Ilkbahar_Soru_Kitapciklari.pdf', alesEskiBolumleri, 49),
  KitapcikKaydi('ales-2015-s', '2015 ALES Sonbahar', 'ALES', '$_a/2015/ALESSONBAHAR/2015_ALES_Sonbahar_Soru_Kitapciklari.pdf', alesEskiBolumleri, 52),
  KitapcikKaydi('ales-2015-i', '2015 ALES İlkbahar', 'ALES', '$_a/2015/ALESILKBAHAR/2015_ALES_Ilkbahar_Soru_Kitapciklari.pdf', alesEskiBolumleri, 49),
  KitapcikKaydi('ales-2014-s', '2014 ALES Sonbahar', 'ALES', '$_a/2014/alessonbahar/2014_ALES_Sonbahar_Soru_Kitapciklari.pdf', alesEskiBolumleri, 52),
  KitapcikKaydi('ales-2014-i', '2014 ALES İlkbahar', 'ALES', '$_a/2014/ALESILKBAHAR/2014_ALES_Ilkbahar_Soru_Kitapciklari.pdf', alesEskiBolumleri, 55),
  KitapcikKaydi('ales-2013-s', '2013 ALES Sonbahar', 'ALES', '$_a/2013/ALESSONBAHAR/2013_ALES_Sonbahar_Soru_Kitapciklari.pdf', alesEskiBolumleri, 64),
  KitapcikKaydi('ales-2013-i', '2013 ALES İlkbahar', 'ALES', '$_e/2213.pdf', alesEskiBolumleri, 61),
  KitapcikKaydi('ales-2012-s', '2012 ALES Sonbahar', 'ALES', '$_e/2230.pdf', alesEskiBolumleri, 60),
  KitapcikKaydi('ales-2012-i', '2012 ALES İlkbahar', 'ALES', '$_e/2220.pdf', alesEskiBolumleri, 63),
  KitapcikKaydi('ales-2011-s', '2011 ALES Sonbahar', 'ALES', '$_e/2240.pdf', alesEskiBolumleri, 63),
  KitapcikKaydi('ales-2011-i', '2011 ALES İlkbahar', 'ALES', '$_e/2236.pdf', alesEskiBolumleri, 67),
  KitapcikKaydi('ales-2010-s', '2010 ALES Sonbahar', 'ALES', '$_a/arsiv/2010/ALES/19_12_2010_ales_sorular.pdf', alesEskiBolumleri, 55),
  KitapcikKaydi('ales-2010-i', '2010 ALES İlkbahar', 'ALES', '$_e/2246.pdf', alesEskiBolumleri, 47),
  KitapcikKaydi('ales-2009-s', '2009 ALES Sonbahar', 'ALES', '$_e/2262.pdf', alesEskiBolumleri, 47),
  KitapcikKaydi('ales-2009-i', '2009 ALES İlkbahar', 'ALES', '$_e/2257.pdf', alesEskiBolumleri, 47),
  KitapcikKaydi('kpss-2021', '2021 KPSS GY-GK', 'KPSS', '$_a/2021/KPSS/SINAVSORULARI/2021_KPSS_Lisans_GYGK.pdf', kpssBolumleri),
  KitapcikKaydi('kpss-2020', '2020 KPSS GY-GK', 'KPSS', '$_a/2020/KPSS/SINAVSORULARI/2020_KPSS_Lisans_GYGK.pdf', kpssBolumleri),
  KitapcikKaydi('kpss-2019', '2019 KPSS GY-GK', 'KPSS', '$_a/2019/KPSS/SINAVSORULARI/2019_Lisans_GYGK.pdf', kpssBolumleri),
  KitapcikKaydi('kpss-2018', '2018 KPSS GY-GK', 'KPSS', '$_a/2018/KPSS/SINAVSORULARI/2018KPSSALANGKGY12112019.pdf', kpssBolumleri),
  KitapcikKaydi('kpss-2017', '2017 KPSS GY-GK', 'KPSS', '$_a/2017/KPSS/SINAVSORULARI/2017KPSSALANGKGY.pdf', kpssBolumleri),
  KitapcikKaydi('kpss-2016', '2016 KPSS GY-GK', 'KPSS', '$_a/2016/KPSS/2016KPSSGenelYetenekGenelKultur.pdf', kpssBolumleri),
  KitapcikKaydi('kpss-2015', '2015 KPSS GY-GK', 'KPSS', '$_a/2015/KPSS/SINAVSORULARI/2015KPSSALANGKGY.pdf', kpssBolumleri),
  KitapcikKaydi('kpss-2014', '2014 KPSS GY-GK', 'KPSS', '$_a/2014/KPSS/SINAVSORULARI/2014KPSSALANCSGKGY.pdf', kpssBolumleri),
  KitapcikKaydi('kpss-2013', '2013 KPSS GY-GK', 'KPSS', '$_a/2013/KPSS1/CS.pdf', kpssBolumleri),
  KitapcikKaydi('kpss-2012', '2012 KPSS GY-GK', 'KPSS', '$_a/2012/KPSS/Lisans/KPSS1_2012_CS_GYGK.pdf', kpssBolumleri),
  KitapcikKaydi('kpss-2011', '2011 KPSS GY-GK', 'KPSS', '$_e/1697.pdf', kpssBolumleri),
  KitapcikKaydi('kpss-2010', '2010 KPSS GY-GK', 'KPSS', '$_a/2010/KPSS/Lisans/2010kpsscsgenyetgenkul.pdf', kpssBolumleri),
  KitapcikKaydi('kpss-2009', '2009 KPSS GY-GK', 'KPSS', '$_a/2009/KPSS/Lisans/2009kpsscsgenyetgenkul2.pdf', kpssBolumleri),
];

/// Telefondaki bir kitapçık ve işaretlemeler. Yalnız telefonda saklanır.
class Kitapcik {
  Kitapcik({
    required this.id,
    required this.ad,
    required this.sinav,
    required this.bolumler,
    this.anahtarSayfa = 0,
    List<List<int?>>? cevap,
    List<List<int?>>? anahtar,
    this.saniye = 0,
    this.sayfa = 0,
    this.sonuc = '',
  })  : cevap = cevap ?? [for (final b in bolumler) List.filled(b.soru, null)],
        anahtar = anahtar ?? [for (final b in bolumler) List.filled(b.soru, null)];

  factory Kitapcik.kayittan(KitapcikKaydi k) => Kitapcik(
      id: k.id, ad: k.ad, sinav: k.sinav, bolumler: k.bolumler, anahtarSayfa: k.anahtarSayfa);

  final String id;
  final String ad;
  final String sinav;
  List<Bolum> bolumler;
  final int anahtarSayfa;
  List<List<int?>> cevap;
  List<List<int?>> anahtar;
  int saniye;
  int sayfa;

  /// Kaydedilmiş son sonucun kısa yazısı.
  String sonuc;

  /// Soru sayısı değişince işaretler korunur, fazlası kesilir.
  void soruSayisi(int b, int n) {
    if (n < 1 || n > 200) return;
    final e = bolumler[b];
    bolumler = [...bolumler]..[b] = Bolum(e.ad, e.test, n);
    List<int?> uydur(List<int?> l) => [for (var i = 0; i < n; i++) i < l.length ? l[i] : null];
    cevap[b] = uydur(cevap[b]);
    anahtar[b] = uydur(anahtar[b]);
  }

  bool get anahtarVar => anahtar.any((b) => b.any((x) => x != null));

  /// Bölümün sonucu; anahtarı girilmeyen (ya da iptal) sorular sayılmaz.
  TestSonucu bolumSonucu(int b) {
    var n = 0, d = 0, y = 0;
    for (var i = 0; i < bolumler[b].soru; i++) {
      final a = anahtar[b][i];
      if (a == null) continue;
      n++;
      final c = cevap[b][i];
      if (c == a) {
        d++;
      } else if (c != null) {
        y++;
      }
    }
    return TestSonucu(soru: n, d: d, y: y);
  }

  /// ÖSYM test kimliğine göre toplam (Sayısal-1 ve Sayısal-2 birleşir).
  Map<String, TestSonucu> testSonuclari() {
    final m = <String, TestSonucu>{};
    for (var b = 0; b < bolumler.length; b++) {
      final t = bolumler[b].test, s = bolumSonucu(b);
      if (t.isEmpty || s.soru == 0) continue;
      final e = m[t];
      m[t] = e == null ? s : TestSonucu(soru: e.soru + s.soru, d: e.d + s.d, y: e.y + s.y);
    }
    return m;
  }

  static String _yaz(List<int?> l) => l.map((x) => x == null ? '-' : 'ABCDE'[x]).join();
  static List<int?> _oku(Object? s, int n) {
    final t = s is String ? s : '';
    return [
      for (var i = 0; i < n; i++)
        i < t.length && 'ABCDE'.contains(t[i]) ? 'ABCDE'.indexOf(t[i]) : null,
    ];
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'ad': ad,
        'sinav': sinav,
        'anahtarSayfa': anahtarSayfa,
        'bolumler': [for (final b in bolumler) [b.ad, b.test, b.soru]],
        'cevap': cevap.map(_yaz).toList(),
        'anahtar': anahtar.map(_yaz).toList(),
        'saniye': saniye,
        'sayfa': sayfa,
        'sonuc': sonuc,
      };

  static Kitapcik? fromMap(Object? m) {
    if (m is! Map || m['id'] is! String || m['bolumler'] is! List) return null;
    final b = <Bolum>[
      for (final x in m['bolumler'] as List)
        if (x case [final String a, final String t, final num n]) Bolum(a, t, n.toInt()),
    ];
    if (b.isEmpty) return null;
    List<List<int?>> dizi(Object? l) => [
          for (var i = 0; i < b.length; i++)
            _oku(l is List && i < l.length ? l[i] : null, b[i].soru),
        ];
    int sayi(Object? v) => v is num ? v.toInt() : 0;
    return Kitapcik(
      id: m['id'] as String,
      ad: '${m['ad'] ?? ''}',
      sinav: '${m['sinav'] ?? ''}',
      bolumler: b,
      anahtarSayfa: sayi(m['anahtarSayfa']),
      cevap: dizi(m['cevap']),
      anahtar: dizi(m['anahtar']),
      saniye: sayi(m['saniye']),
      sayfa: sayi(m['sayfa']),
      sonuc: '${m['sonuc'] ?? ''}',
    );
  }
}

/// Kitapçık dosyaları uygulamanın telefondaki özel klasöründedir.
class KitapcikDepo {
  KitapcikDepo._();

  static Future<Directory> _klasor() async {
    final d = Directory('${(await getApplicationDocumentsDirectory()).path}/kitapciklar');
    if (!await d.exists()) await d.create(recursive: true);
    return d;
  }

  static Future<File> pdf(String id) async => File('${(await _klasor()).path}/$id.pdf');
  static Future<File> _json(String id) async => File('${(await _klasor()).path}/$id.json');

  static Future<List<Kitapcik>> hepsi() async {
    final l = <Kitapcik>[];
    await for (final f in (await _klasor()).list()) {
      if (f is! File || !f.path.endsWith('.json')) continue;
      try {
        final k = Kitapcik.fromMap(jsonDecode(await f.readAsString()));
        if (k != null && await (await pdf(k.id)).exists()) l.add(k);
      } catch (_) {
        // Bozuk kayıt listeyi durdurmasın.
      }
    }
    return l;
  }

  static Future<void> kaydet(Kitapcik k) async {
    final f = await _json(k.id);
    final g = File('${f.path}.yeni');
    await g.writeAsString(jsonEncode(k.toMap()), flush: true);
    await g.rename(f.path);
  }

  static Future<void> sil(String id) async {
    for (final f in [await pdf(id), await _json(id)]) {
      if (await f.exists()) await f.delete();
    }
  }

  static bool pdfMi(List<int> b) =>
      b.length > 4 && b[0] == 0x25 && b[1] == 0x50 && b[2] == 0x44 && b[3] == 0x46;

  static Future<void> dosyadan(String id, List<int> icerik) async {
    if (!pdfMi(icerik)) throw Exception('Seçilen dosya PDF değil.');
    await (await pdf(id)).writeAsBytes(icerik, flush: true);
  }

  /// PDF'yi ÖSYM'nin adresinden telefona indirir. [ilerleme]: 0-1, bilinmiyorsa null.
  static Future<void> indir(String id, String adres, void Function(double?) ilerleme) async {
    final istemci = http.Client();
    try {
      final istek = http.Request('GET', Uri.parse(adres))
        ..headers['User-Agent'] = 'Mozilla/5.0 (Linux; Android 14) EgitimTakip';
      final y = await istemci.send(istek).timeout(const Duration(seconds: 30));
      if (y.statusCode != 200) {
        throw Exception('ÖSYM sayfası dosyayı vermedi (${y.statusCode}).');
      }
      final toplam = y.contentLength ?? 0;
      final b = BytesBuilder(copy: false);
      await for (final p in y.stream.timeout(const Duration(seconds: 30))) {
        b.add(p);
        ilerleme(toplam > 0 ? b.length / toplam : null);
      }
      final icerik = b.takeBytes();
      if (toplam > 0 && icerik.length < toplam) throw Exception('İndirme yarım kaldı.');
      await dosyadan(id, icerik);
    } finally {
      istemci.close();
    }
  }
}
