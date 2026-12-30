import 'package:flutter/material.dart';

import '../../calisma_durumu.dart';
import '../../lgs.dart' show Dyb;
import '../../models.dart';
import '../../osym.dart';
import '../../services/ags_icerik.dart';
import '../../services/seslendirme.dart';
import '../../services/takip_db.dart';
import '../../widgets/common.dart';
import 'ags_tab.dart' show CozumEkrani;

/// Hedefin içerikteki sınavları (ADL -> AOF).
Set<String> icerikSinavlari(String hedef) =>
    {for (final p in hedefParcalari(hedef)) p == 'ADL' ? 'AOF' : p};

/// Plandaki bloğun ders anlatımını açar.
Future<void> planDersiAc(BuildContext context, Student student, AppUser me, String hedef,
    String ders, String konu) async {
  final nav = Navigator.of(context);
  final ic = await AgsIcerik.hazirlik();
  final k = ic.planKonusu(ders, konu, icerikSinavlari(hedef));
  if (!context.mounted) return;
  if (k == null) {
    showInfo(context, '$ders için uygulamada henüz anlatım yok.');
    return;
  }
  final liste = ic.dersKonulari(k.ders);
  await nav.push(MaterialPageRoute(
    builder: (_) => AnlatimEkrani(
      student: student,
      me: me,
      icerik: ic,
      konular: liste,
      ilk: liste.indexWhere((x) => x.anlatim.id == k.anlatim.id),
    ),
  ));
}

/// Çözülen soruları ilerlemeye ve (verilirse) soru takibine yazar.
Future<void> cozumKaydet(String sid, AppUser me, CalismaDurumu durum, List<AgsSoru> sorular,
    List<int?> cevaplar,
    {DersKonusu? konu}) async {
  final sonuc = {
    for (var i = 0; i < sorular.length; i++) sorular[i].id: cevaplar[i] == sorular[i].cevap,
  };
  await TakipDb.calismaKaydet(sid, me, durum.cozuldu(sonuc, anlatim: konu?.anlatim.id));
  if (konu == null) return;
  var d = 0, y = 0, b = 0;
  for (var i = 0; i < sorular.length; i++) {
    cevaplar[i] == null ? b++ : (cevaplar[i] == sorular[i].cevap ? d++ : y++);
  }
  await TakipDb.soruKaydet(sid, me,
      tur: 'konu',
      tarih: DateTime.now(),
      ders: konu.dersAdi,
      konu: konu.konuAdi,
      sonuc: Dyb(d, y, b),
      not: 'Ders Çalış testi');
}

enum _Tur { baslik, madde, ornek, metin }

class _Parca {
  const _Parca(this.tur, this.yazi);
  final _Tur tur;
  final String yazi;

  static List<_Parca> coz(String metin) => [
        for (final s in metin.split('\n'))
          if (s.startsWith('## '))
            _Parca(_Tur.baslik, s.substring(3))
          else if (s.startsWith('- '))
            _Parca(_Tur.madde, s.substring(2))
          else if (s.startsWith('> '))
            _Parca(_Tur.ornek, s.substring(2))
          else if (s.trim().isNotEmpty)
            _Parca(_Tur.metin, s),
      ];
}

/// Ders anlatımı: okunur, sesli dinlenir, altında konu testi çözülür.
class AnlatimEkrani extends StatefulWidget {
  const AnlatimEkrani({
    super.key,
    required this.student,
    required this.me,
    required this.icerik,
    required this.konular,
    required this.ilk,
    this.dinle = false,
  });

  final Student student;
  final AppUser me;
  final AgsIcerik icerik;
  final List<DersKonusu> konular;
  final int ilk;

  /// Açılır açılmaz okumaya başlasın.
  final bool dinle;

  static double sonHiz = 1.0;
  static bool pesPese = true;

  @override
  State<AnlatimEkrani> createState() => _AnlatimEkraniState();
}

class _AnlatimEkraniState extends State<AnlatimEkrani> {
  final _ses = Seslendirici();
  final _kaydirma = ScrollController();
  late final _durum = LiveValue(TakipDb.calisma(widget.student.id));
  late int _i = widget.ilk.clamp(0, widget.konular.length - 1);
  late List<_Parca> _parcalar;
  List<GlobalKey> _anahtarlar = const [];
  int _sonSira = -1;

  DersKonusu get _k => widget.konular[_i];

  @override
  void initState() {
    super.initState();
    _ses.hiz = AnlatimEkrani.sonHiz;
    _ses.bitti = _dinlendi;
    _ses.addListener(_izle);
    _yukle();
    if (widget.dinle) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _ses.oynat(0));
    }
  }

  @override
  void dispose() {
    _ses.removeListener(_izle);
    _ses.dispose();
    _durum.dispose();
    _kaydirma.dispose();
    super.dispose();
  }

  void _yukle() {
    _parcalar = _Parca.coz(_k.anlatim.metin);
    _anahtarlar = [for (final _ in _parcalar) GlobalKey()];
    _sonSira = -1;
    _ses.yukle([
      for (final p in _parcalar) p.tur == _Tur.ornek ? 'Örnek. ${p.yazi}' : p.yazi,
    ]);
  }

  /// Okunan satır ekranda kalsın.
  void _izle() {
    if (!mounted) return;
    setState(() {});
    if (!_ses.caliyor || _ses.sira == _sonSira || _ses.sira >= _anahtarlar.length) return;
    _sonSira = _ses.sira;
    final c = _anahtarlar[_sonSira].currentContext;
    if (c != null) {
      Scrollable.ensureVisible(c,
          alignment: 0.3, duration: const Duration(milliseconds: 300));
    }
  }

  Future<void> _okundu({bool evet = true}) async {
    final d = _durum.value;
    if (d == null || d.okunan.contains(_k.anlatim.id) == evet) return;
    await runSafe(
        context,
        () => TakipDb.calismaKaydet(
            widget.student.id, widget.me, d.okundu(_k.anlatim.id, evet: evet)));
  }

  void _dinlendi() {
    if (!mounted) return;
    _okundu();
    if (AnlatimEkrani.pesPese && _i < widget.konular.length - 1) {
      _git(_i + 1);
      _ses.oynat(0);
    }
  }

  void _git(int i) {
    setState(() {
      _i = i;
      _yukle();
    });
    if (_kaydirma.hasClients) _kaydirma.jumpTo(0);
  }

  Future<void> _test() async {
    final sorular = widget.icerik.konuSorulari(_k);
    if (sorular.isEmpty) {
      showInfo(context, 'Bu konunun testi henüz yok.');
      return;
    }
    await _ses.durdur();
    if (!mounted) return;
    await _okundu();
    if (!mounted) return;
    final k = _k;
    await Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => CozumEkrani(
        baslik: k.anlatim.ad,
        sorular: sorular,
        icerik: widget.icerik,
        pratik: true,
        bolen: k.ders.sinav == 'AOF' ? 0 : 4,
        kayitMesaji: 'Test sonucu kaydedildi',
        kaydet: (c) => cozumKaydet(widget.student.id, widget.me,
            _durum.value ?? const CalismaDurumu(), sorular, c,
            konu: k),
      ),
    ));
  }

  Widget _satir(int i) {
    final p = _parcalar[i];
    final t = Theme.of(context);
    final cs = t.colorScheme;
    final okunuyor = _ses.caliyor && _ses.sira == i;
    final govde = t.textTheme.bodyLarge?.copyWith(height: 1.5);
    final Widget ic = switch (p.tur) {
      _Tur.baslik => Padding(
          padding: const EdgeInsets.only(top: 14),
          child: Text(p.yazi,
              style: t.textTheme.titleMedium
                  ?.copyWith(fontWeight: FontWeight.w800, color: cs.primary)),
        ),
      _Tur.madde => Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('•  ', style: govde),
          Expanded(child: Text(p.yazi, style: govde)),
        ]),
      _Tur.ornek => Container(
          width: double.infinity,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
              color: cs.secondaryContainer, borderRadius: BorderRadius.circular(12)),
          child: Text('Örnek: ${p.yazi}',
              style: govde?.copyWith(color: cs.onSecondaryContainer)),
        ),
      _Tur.metin => Text(p.yazi, style: govde),
    };
    return InkWell(
      key: _anahtarlar[i],
      borderRadius: BorderRadius.circular(8),
      onTap: () => _ses.oynat(i),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 5),
        decoration: BoxDecoration(
          color: okunuyor ? cs.primaryContainer.withValues(alpha: 0.6) : null,
          borderRadius: BorderRadius.circular(8),
        ),
        child: ic,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final soru = widget.icerik.konuSorulari(_k).length;
    return Scaffold(
      appBar: AppBar(
        title: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(_k.anlatim.ad, overflow: TextOverflow.ellipsis),
          Text('${_k.ders.ad} • ${_i + 1} / ${widget.konular.length}',
              style: Theme.of(context).textTheme.bodySmall),
        ]),
        actions: [
          ListenableBuilder(
            listenable: _durum,
            builder: (context, _) {
              final okundu = _durum.value?.okunan.contains(_k.anlatim.id) ?? false;
              return IconButton(
                tooltip: okundu ? 'Bitirdim işaretini kaldır' : 'Bitirdim',
                icon: Icon(okundu ? Icons.check_circle : Icons.check_circle_outline,
                    color: okundu ? Colors.green : null),
                onPressed: () => _okundu(evet: !okundu),
              );
            },
          ),
        ],
      ),
      // Bütün satırlar kurulu olsun ki okunan satıra kaydırılabilsin.
      body: SingleChildScrollView(
        controller: _kaydirma,
        padding: const EdgeInsets.fromLTRB(14, 4, 14, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < _parcalar.length; i++) _satir(i),
            const SizedBox(height: 16),
            FilledButton.icon(
              style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(50)),
              onPressed: _test,
              icon: const Icon(Icons.quiz_outlined),
              label: Text('Konu testini çöz ($soru soru)'),
            ),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Material(
          elevation: 8,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(8, 4, 8, 4),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (_ses.hata != null)
                  Padding(
                    padding: const EdgeInsets.all(6),
                    child: Text(_ses.hata!,
                        style: TextStyle(color: Theme.of(context).colorScheme.error)),
                  ),
                Row(
                  children: [
                    IconButton(
                      tooltip: 'Önceki konu',
                      onPressed: _i == 0 ? null : () => _git(_i - 1),
                      icon: const Icon(Icons.skip_previous),
                    ),
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: _ses.caliyor ? _ses.durdur : _ses.oynat,
                        icon: Icon(_ses.caliyor ? Icons.pause : Icons.headphones_outlined),
                        label: Text(_ses.caliyor
                            ? 'Duraklat'
                            : (_ses.sira > 0 && _ses.sira < _parcalar.length
                                ? 'Devam et'
                                : 'Dinle')),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Sonraki konu',
                      onPressed: _i == widget.konular.length - 1 ? null : () => _git(_i + 1),
                      icon: const Icon(Icons.skip_next),
                    ),
                    PopupMenuButton<double>(
                      tooltip: 'Okuma ayarları',
                      icon: const Icon(Icons.speed),
                      onSelected: (h) {
                        if (h == 0) {
                          setState(() => AnlatimEkrani.pesPese = !AnlatimEkrani.pesPese);
                        } else {
                          AnlatimEkrani.sonHiz = h;
                          _ses.hizAyarla(h);
                        }
                      },
                      itemBuilder: (_) => [
                        for (final (h, ad) in const [
                          (0.8, 'Yavaş'),
                          (1.0, 'Normal'),
                          (1.2, 'Biraz hızlı'),
                          (1.5, 'Hızlı'),
                        ])
                          CheckedPopupMenuItem(value: h, checked: _ses.hiz == h, child: Text(ad)),
                        const PopupMenuDivider(),
                        CheckedPopupMenuItem(
                          value: 0,
                          checked: AnlatimEkrani.pesPese,
                          child: const Text('Bitince sonraki konuya geç'),
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
