import 'dart:math';

import 'package:flutter/material.dart';

import '../../calisma_donemi.dart';
import '../../calisma_durumu.dart';
import '../../lgs.dart' show Dyb;
import '../../models.dart';
import '../../osym.dart';
import '../../services/ags_icerik.dart';
import '../../services/kitapcik.dart' show osymKitapciklari;
import '../../services/osym_db.dart';
import '../../services/takip_db.dart';
import '../../widgets/common.dart';
import 'ags_tab.dart' show CozumEkrani, YarimDeneme, WebSayfa, dersIkonlari;
import 'ders_calis.dart';
import 'kitapcik_ekrani.dart' show KitapcikListesi;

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

/// DERS ÇALIŞ: seçilen sınavların (ALES, KPSS, AÖF Adalet) sesli ders
/// anlatımları, konu testleri, denemeleri ve resmî çıkmış soru sayfaları.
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
  late final _durum = LiveValue(TakipDb.calisma(sid));
  late final _yarimlar = LiveValue(TakipDb.yarimDenemeler(sid));
  late String _sinav = _ilkSinav();
  AgsIcerik? _icerik;
  String? _hata;

  /// Takvimde sırası gelen sınav (ALES, sonra Adalet, sonra KPSS).
  String _ilkSinav() {
    final ad = calismaDonemi(widget.hedef, DateTime.now())?.ad ?? '';
    for (final s in _sinavlar) {
      if (ad.startsWith(s == 'AOF' ? 'Adalet' : s)) return s;
    }
    return _sinavlar.first;
  }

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
    _durum.dispose();
    _yarimlar.dispose();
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

  Future<void> _anlatimAc(AgsIcerik ic, DersKonusu k, {bool dinle = false}) {
    final l = ic.dersKonulari(k.ders);
    return Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => AnlatimEkrani(
        student: widget.student,
        me: widget.me,
        icerik: ic,
        konular: l,
        ilk: l.indexWhere((x) => x.anlatim.id == k.anlatim.id),
        dinle: dinle,
      ),
    ));
  }

  /// En az ilerlenen dersin sıradaki konusu; hepsi bittiyse null.
  DersKonusu? _siradaki(AgsIcerik ic, List<AgsDers> dersler, Set<String> okunan) {
    DersKonusu? en;
    var enAz = 2.0;
    for (final d in dersler) {
      final l = ic.dersKonulari(d);
      final kalan = l.where((k) => !okunan.contains(k.anlatim.id)).toList();
      if (kalan.isEmpty) continue;
      final oran = 1 - kalan.length / l.length;
      if (oran < enAz) {
        enAz = oran;
        en = kalan.first;
      }
    }
    return en;
  }

  /// Bitirilen konulardan (yoksa hepsinden) güne göre değişen 10 soru.
  List<AgsSoru> _gununSorulari(AgsIcerik ic, List<AgsDers> dersler, Set<String> okunan) {
    final hepsi = <AgsSoru>[], bitenler = <AgsSoru>[];
    for (final k in dersler.expand(ic.dersKonulari)) {
      final l = ic.konuSorulari(k);
      hepsi.addAll(l);
      if (okunan.contains(k.anlatim.id)) bitenler.addAll(l);
    }
    final g = DateTime.now();
    final kaynak = {for (final s in bitenler.length >= 10 ? bitenler : hepsi) s.id: s}.values.toList()
      ..shuffle(Random(g.year * 1000 + g.month * 50 + g.day));
    return kaynak.take(10).toList();
  }

  Future<void> _karisikCoz(AgsIcerik ic, String baslik, List<AgsSoru> sorular) =>
      Navigator.of(context).push(MaterialPageRoute(
        builder: (_) => CozumEkrani(
          baslik: baslik,
          sorular: sorular,
          icerik: ic,
          pratik: true,
          bolen: _sinav == 'AOF' ? 0 : 4,
          kayitMesaji: 'Kaydedildi',
          kaydet: (c) =>
              cozumKaydet(sid, widget.me, _durum.value ?? const CalismaDurumu(), sorular, c),
        ),
      ));

  YarimDeneme? _yarim(HazirDeneme d) =>
      YarimDeneme.oku(_yarimlar.value?[d.id], d.sorular);

  Future<void> _yarimYaz(HazirDeneme d, YarimDeneme? y) => TakipDb.yarimDenemeKaydet(
      sid, widget.me, {...?_yarimlar.value}..[d.id] = y?.toMap()
        ..removeWhere((_, v) => v == null));

  Future<void> _denemeAc(HazirDeneme d, AgsIcerik ic) async {
    final aof = d.sinav == 'AOF';
    final yarim = _yarim(d);
    if (!mounted) return;
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => CozumEkrani(
        baslik: d.ad,
        sorular: d.sorular,
        icerik: ic,
        pratik: false,
        bolen: aof ? 0 : 4,
        dakika: d.dakika,
        yarim: yarim,
        araVer: (y) => _yarimYaz(d, y),
        kayitMesaji: aof
            ? 'Sonuç Soru Takibi\'ne kaydedildi'
            : 'Sonuç ÖSYM Sınavları sekmesine kaydedildi',
        kaydet: (c) async {
          await _kaydet(d, c, ic);
          await cozumKaydet(
              sid, widget.me, _durum.value ?? const CalismaDurumu(), d.sorular, c);
          if (_yarimlar.value?.containsKey(d.id) ?? false) await _yarimYaz(d, null);
        },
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
      listenable: Listenable.merge([_sonuclar, _girisler, _durum, _yarimlar]),
      builder: (context, _) {
        final durum = _durum.value ?? const CalismaDurumu();
        final siradaki = _siradaki(ic, dersler, durum.okunan);
        final dersIdleri = {for (final d in dersler) d.id};
        final yanlislar = ic.sorular
            .where((s) => durum.yanlislar.contains(s.id) && dersIdleri.contains(s.ders))
            .take(30)
            .toList();
        return ListView(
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
          _siradakiKart(ic, siradaki),
          Card(
            child: Column(children: [
              ListTile(
                leading: const Icon(Icons.today_outlined),
                title: const Text('Günün 10 sorusu'),
                subtitle: const Text('Bitirdiğin konulardan karışık'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => _karisikCoz(
                    ic, 'Günün 10 sorusu', _gununSorulari(ic, dersler, durum.okunan)),
              ),
              if (yanlislar.isNotEmpty)
                ListTile(
                  leading: const Icon(Icons.replay, color: Colors.red),
                  title: Text('Yanlışlarım (${yanlislar.length}${yanlislar.length == 30 ? '+' : ''})'),
                  subtitle: const Text('Doğru çözünce listeden çıkar'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => _karisikCoz(ic, 'Yanlışlarım', yanlislar),
                ),
            ]),
          ),
          const SectionTitle('Dersler'),
          for (final d in dersler) _dersKarti(ic, d, durum),
          SectionTitle(aof ? 'Ders denemeleri' : 'Denemeler'),
          for (final d in ic.denemeler.where((d) => d.sinav == _sinav))
            Card(
              child: ListTile(
                leading: Icon(
                    _sonuc(d) == null ? Icons.assignment_outlined : Icons.check_circle,
                    color: _sonuc(d) == null ? null : Colors.green),
                title: Text(d.ad, style: const TextStyle(fontWeight: FontWeight.w700)),
                subtitle: Text('${d.sorular.length} soru'
                    '${d.dakika > 0 ? ' • ${d.dakika} dk' : ''}'
                    '${_yarim(d) == null ? '' : ' • yarım kaldı, sürdür'}'
                    '${_sonuc(d) == null ? '' : ' • ${_sonuc(d)}'}'),
                trailing: const Icon(Icons.play_arrow),
                onTap: () => _denemeAc(d, ic),
              ),
            ),
          const SectionTitle('Çıkmış sorular'),
          Card(
            child: aof
                ? Column(children: [
                    for (final c in cikmisSorular[_sinav]!)
                      ListTile(
                        leading: const Icon(Icons.history_edu_outlined),
                        title: Text(c.$1),
                        subtitle: Text(c.$2),
                        trailing: const Icon(Icons.open_in_new),
                        onTap: () => Navigator.of(context).push(MaterialPageRoute(
                          builder: (_) => WebSayfa(baslik: c.$1, adres: c.$3),
                        )),
                      ),
                  ])
                : ListTile(
                    leading: const Icon(Icons.history_edu_outlined),
                    title: Text('Çıkmış ${_sinavAdi[_sinav]} soruları',
                        style: const TextStyle(fontWeight: FontWeight.w700)),
                    subtitle: Text(
                        '${osymKitapciklari.where((k) => k.sinav == _sinav).length} tam kitapçık: '
                        'indir, burada çöz, netini gör'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => Navigator.of(context).push(MaterialPageRoute(
                      builder: (_) => KitapcikListesi(
                        student: widget.student,
                        me: widget.me,
                        sinav: _sinav,
                        sayfalar: cikmisSorular[_sinav] ?? const [],
                      ),
                    )),
                  ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 8, 4, 0),
            child: Text(
              aof
                  ? 'Anlatım ve sorular genel konulara göre özgün hazırlandı, bir uzman denetiminden '
                      'geçmedi. Sınavda eKampüs\'teki güncel ders kitabından sorumlusun; sınavdan '
                      'önce oradaki ünite özetleri ve çıkmış sorularla karşılaştır.'
                  : 'Anlatım ve sorular özgündür, ÖSYM\'ye ait değildir ve bir uzman denetiminden '
                      'geçmedi. KPSS denemesinde güncel bilgi sorusu yoktur. '
                      'ÖSYM son yıllarda soruların yalnız bir bölümünü yayımlıyor. '
                      'Hatalı gördüğün soruyu bildir.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
        ],
      );
      },
    );
  }

  Widget _siradakiKart(AgsIcerik ic, DersKonusu? k) {
    final cs = Theme.of(context).colorScheme;
    return Card(
      color: cs.primaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(k == null ? 'Bütün konuları bitirdin' : 'Sıradaki konu',
                style: TextStyle(color: cs.onPrimaryContainer)),
            if (k == null)
              Text('Deneme çöz, yanlışlarını tekrar et.',
                  style: TextStyle(color: cs.onPrimaryContainer))
            else ...[
              Text(k.anlatim.ad,
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w800, color: cs.onPrimaryContainer)),
              Text('${k.ders.ad} • ${ic.konuSorulari(k).length} soruluk test',
                  style: TextStyle(color: cs.onPrimaryContainer)),
              const SizedBox(height: 12),
              Row(children: [
                Expanded(
                  child: FilledButton.icon(
                    onPressed: () => _anlatimAc(ic, k),
                    icon: const Icon(Icons.menu_book_outlined),
                    label: const Text('Oku'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: FilledButton.tonalIcon(
                    onPressed: () => _anlatimAc(ic, k, dinle: true),
                    icon: const Icon(Icons.headphones_outlined),
                    label: const Text('Dinle'),
                  ),
                ),
              ]),
            ],
          ],
        ),
      ),
    );
  }

  Widget _dersKarti(AgsIcerik ic, AgsDers d, CalismaDurumu durum) {
    final l = ic.dersKonulari(d);
    final biten = l.where((k) => durum.okunan.contains(k.anlatim.id)).length;
    return Card(
      child: ExpansionTile(
        key: PageStorageKey('ders-${d.id}'),
        leading: CircleAvatar(child: Icon(dersIkonlari[d.id] ?? Icons.book_outlined)),
        title: Text(d.ad, style: const TextStyle(fontWeight: FontWeight.w700)),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('$biten / ${l.length} konu'),
            const SizedBox(height: 4),
            LinearProgressIndicator(value: l.isEmpty ? 0 : biten / l.length),
          ],
        ),
        children: [
          for (final k in l)
            ListTile(
              dense: true,
              leading: Icon(
                  durum.okunan.contains(k.anlatim.id)
                      ? Icons.check_circle
                      : Icons.radio_button_unchecked,
                  color: durum.okunan.contains(k.anlatim.id) ? Colors.green : null),
              title: Text(k.anlatim.ad),
              subtitle: Text(durum.testler[k.anlatim.id] == null
                  ? '${ic.konuSorulari(k).length} soru'
                  : 'Son test: ${durum.testler[k.anlatim.id]!.$1} / ${durum.testler[k.anlatim.id]!.$2} doğru'),
              trailing: IconButton(
                tooltip: 'Dinle',
                icon: const Icon(Icons.headphones_outlined),
                onPressed: () => _anlatimAc(ic, k, dinle: true),
              ),
              onTap: () => _anlatimAc(ic, k),
            ),
        ],
      ),
    );
  }
}
