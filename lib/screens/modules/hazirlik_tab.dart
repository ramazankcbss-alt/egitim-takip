import 'package:flutter/material.dart';

import '../../lgs.dart' show Dyb;
import '../../models.dart';
import '../../osym.dart';
import '../../services/ags_icerik.dart';
import '../../services/osym_db.dart';
import '../../services/takip_db.dart';
import '../../widgets/common.dart';
import 'ags_tab.dart' show CozumEkrani, DersEkrani, WebSayfa, dersIkonlari;

const _kaynak = 'hazirlik';
const _osym = 'https://www.osym.gov.tr';

/// Resmî çıkmış soru sayfaları: sınav -> (ad, açıklama, adres). ÖSYM soruları
/// izinsiz çoğaltılamadığı için uygulamaya kopyalanmaz, sayfası açılır.
const cikmisSorular = <String, List<(String, String, String)>>{
  'ALES': [
    ('ALES/1 kitapçıkları', 'Yıllara göre', '$_osym/SinavGrubu/Menu/374'),
    ('ALES/2 kitapçıkları', 'Yıllara göre', '$_osym/SinavGrubu/Menu/392'),
    ('ALES/3 kitapçıkları', 'Yıllara göre', '$_osym/SinavGrubu/Menu/404'),
    ('ALES ilkbahar dönemi', 'Eski yıllar', '$_osym/SinavGrubu/Menu/1862'),
    ('ALES sonbahar dönemi', 'Eski yıllar', '$_osym/SinavGrubu/Menu/1865'),
  ],
  'KPSS': [
    ('KPSS, bütün yıllar', '2006 ve sonrası', '$_osym/SinavGrubu/Menu/344'),
    ('2016 KPSS Lisans', 'Kitapçığın tamamı',
        '$_osym/2016kpss-lisans-sinavi-temel-soru-kitapciklari-ve-cevap-anahtarlari'),
    ('2013 KPSS Lisans', 'Kitapçığın tamamı',
        '$_osym/2013kpss-lisans-soru-kitapciklari-ve-cevap-anahtarlari'),
    ('2012 KPSS Lisans', 'Kitapçığın tamamı', '$_osym/2012kpss-lisans-sorular-ve-yanitlar'),
    ('2010 KPSS Lisans', 'Kitapçığın tamamı', '$_osym/2010kpss-lisans-sorular-ve-yanitlar'),
  ],
  'AOF': [
    ('Anadolum eKampüs', 'Öğrenci girişiyle: ders kitapları, deneme ve çıkmış sorular',
        'https://ekampus.anadolu.edu.tr'),
  ],
};

const _sinavAdi = {'ALES': 'ALES', 'KPSS': 'KPSS', 'AOF': 'Adalet (AÖF)'};

/// HAZIRLIK: seçilen sınavların (ALES, KPSS, AÖF Adalet) denemeleri, ders ders
/// soru bankası ve resmî çıkmış soru sayfaları.
class HazirlikTab extends StatefulWidget {
  const HazirlikTab(
      {super.key, required this.student, required this.me, required this.hedef});

  final Student student;
  final AppUser me;
  final String hedef;

  @override
  State<HazirlikTab> createState() => _HazirlikTabState();
}

class _HazirlikTabState extends State<HazirlikTab> {
  String get sid => widget.student.id;
  late final _sonuclar = LiveValue(OsymDb.sonuclar(sid));
  late final _girisler = LiveValue(TakipDb.sorular(sid));
  late final List<String> _sinavlar = [
    for (final p in hedefParcalari(widget.hedef)) p == 'ADL' ? 'AOF' : p,
  ];
  late String _sinav = _sinavlar.first;
  AgsIcerik? _icerik;
  String? _hata;

  @override
  void initState() {
    super.initState();
    AgsIcerik.hazirlik().then((i) {
      if (mounted) setState(() => _icerik = i);
    }).catchError((Object e) {
      if (mounted) setState(() => _hata = 'İçerik açılamadı: $e');
    });
  }

  @override
  void dispose() {
    _sonuclar.dispose();
    _girisler.dispose();
    super.dispose();
  }

  String _aofNotu(HazirDeneme d) => 'Hazırlık testi: ${d.ad}';

  /// Çözülmüşse kısa sonuç ("12 D / 5 Y"), çözülmemişse null.
  String? _sonuc(HazirDeneme d) {
    if (d.sinav == 'AOF') {
      for (final g in _girisler.value ?? const <SoruGirisi>[]) {
        if (g.not == _aofNotu(d)) return '${g.toplam.d} D / ${g.toplam.y} Y';
      }
      return null;
    }
    for (final s in _sonuclar.value ?? const <OsymSonuc>[]) {
      if (s.kaynak == _kaynak && s.ad == d.ad) return '${s.toplamD} D / ${s.toplamY} Y';
    }
    return null;
  }

  Future<void> _kaydet(HazirDeneme d, List<int?> cevaplar, AgsIcerik ic) async {
    if (d.sinav == 'AOF') {
      final dersler = <String, Dyb>{};
      for (var i = 0; i < d.sorular.length; i++) {
        final ad = ic.ders(d.sorular[i].ders)!.takip;
        final c = cevaplar[i];
        dersler[ad] = (dersler[ad] ?? Dyb.bos) +
            (c == null
                ? const Dyb(0, 0, 1)
                : (c == d.sorular[i].cevap ? const Dyb(1, 0, 0) : const Dyb(0, 1, 0)));
      }
      return TakipDb.soruKaydet(sid, widget.me,
          tur: 'karma', tarih: DateTime.now(), dersler: dersler, not: _aofNotu(d));
    }
    final testler = <String, List<int>>{}; // test -> [soru, doğru, yanlış]
    final konular = <String, int>{};
    for (var i = 0; i < d.sorular.length; i++) {
      final s = d.sorular[i];
      final test = ic.ders(s.ders)!.test;
      final t = testler.putIfAbsent(test, () => [0, 0, 0]);
      t[0]++;
      if (cevaplar[i] == s.cevap) {
        t[1]++;
      } else {
        if (cevaplar[i] != null) t[2]++;
        konular['$test|${s.konu}'] = (konular['$test|${s.konu}'] ?? 0) + 1;
      }
    }
    await OsymDb.kaydet(
      sid,
      widget.me,
      tur: d.sinav,
      ad: d.ad,
      tarih: DateTime.now(),
      resmi: false,
      kaynak: _kaynak,
      testler: {
        for (final e in testler.entries)
          e.key: TestSonucu(soru: e.value[0], d: e.value[1], y: e.value[2]),
      },
      puanlar: const {},
      konuHata: konular,
    );
  }

  void _denemeAc(HazirDeneme d, AgsIcerik ic) {
    final aof = d.sinav == 'AOF';
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => CozumEkrani(
        baslik: d.ad,
        sorular: d.sorular,
        icerik: ic,
        pratik: false,
        bolen: aof ? 0 : 4,
        kayitMesaji: aof
            ? 'Sonuç Soru Takibi\'ne kaydedildi'
            : 'Sonuç ÖSYM Sınavları sekmesine kaydedildi',
        kaydet: (c) => _kaydet(d, c, ic),
      ),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final ic = _icerik;
    if (_hata != null) return EmptyState(icon: Icons.error_outline, text: _hata!);
    if (ic == null) return const Loading();
    final aof = _sinav == 'AOF';
    final dersler = ic.dersler.where((d) => d.sinav == _sinav).toList();
    return ListenableBuilder(
      listenable: Listenable.merge([_sonuclar, _girisler]),
      builder: (context, _) => ListView(
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 32),
        children: [
          if (_sinavlar.length > 1)
            Wrap(
              spacing: 6,
              children: [
                for (final s in _sinavlar)
                  ChoiceChip(
                    label: Text(_sinavAdi[s] ?? s),
                    selected: _sinav == s,
                    onSelected: (_) => setState(() => _sinav = s),
                  ),
              ],
            ),
          SectionTitle(aof ? 'Ders denemeleri' : 'Denemeler'),
          for (final d in ic.denemeler.where((d) => d.sinav == _sinav))
            Card(
              child: ListTile(
                leading: Icon(
                    _sonuc(d) == null ? Icons.assignment_outlined : Icons.check_circle,
                    color: _sonuc(d) == null ? null : Colors.green),
                title: Text(d.ad, style: const TextStyle(fontWeight: FontWeight.w700)),
                subtitle: Text('${d.sorular.length} soru'
                    '${_sonuc(d) == null ? '' : ' • ${_sonuc(d)}'}'),
                trailing: const Icon(Icons.play_arrow),
                onTap: () => _denemeAc(d, ic),
              ),
            ),
          const SectionTitle('Ders ders soru bankası'),
          for (final d in dersler)
            Card(
              child: ListTile(
                leading: CircleAvatar(child: Icon(dersIkonlari[d.id] ?? Icons.book_outlined)),
                title: Text(d.ad),
                subtitle:
                    Text('${d.konular.length} konu • ${ic.dersSorulari(d.id).length} soru'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.of(context).push(MaterialPageRoute(
                  builder: (_) => DersEkrani(ders: d, icerik: ic, bolen: aof ? 0 : 4),
                )),
              ),
            ),
          const SectionTitle('Çıkmış sorular (resmî sayfa)'),
          Card(
            child: Column(children: [
              for (final c in cikmisSorular[_sinav] ?? const <(String, String, String)>[])
                ListTile(
                  leading: const Icon(Icons.history_edu_outlined),
                  title: Text(c.$1),
                  subtitle: Text(c.$2),
                  trailing: const Icon(Icons.open_in_new),
                  onTap: () => Navigator.of(context).push(MaterialPageRoute(
                    builder: (_) => WebSayfa(baslik: c.$1, adres: c.$3),
                  )),
                ),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 8, 4, 0),
            child: Text(
              aof
                  ? 'Sorular genel konulara göre özgün hazırlandı. Sınavda eKampüs\'teki güncel '
                      'ders kitabından sorumlusun; asıl kaynağın o kitap olsun.'
                  : 'Sorular özgündür, ÖSYM\'ye ait değildir. Mini deneme gerçek sınavdan kısadır. '
                      'ÖSYM son yıllarda soruların yalnız bir bölümünü yayımlıyor. '
                      'Hatalı gördüğün soruyu bildir.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
        ],
      ),
    );
  }
}
