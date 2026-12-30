import 'dart:async';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:flutter_pdfview/flutter_pdfview.dart';
import 'package:path_provider/path_provider.dart';

import '../../models.dart';
import '../../osym.dart';
import '../../services/anahtar_okuyucu.dart';
import '../../services/kitapcik.dart';
import '../../services/osym_db.dart';
import '../../widgets/common.dart';
import 'ags_tab.dart' show WebSayfa;

String _sure(int sn) =>
    '${sn ~/ 3600 > 0 ? '${sn ~/ 3600}:' : ''}${(sn % 3600 ~/ 60).toString().padLeft(2, '0')}:${(sn % 60).toString().padLeft(2, '0')}';

/// İndirir (gerekirse) ve çözme ekranını açar.
Future<void> kitapcikIndirAc(BuildContext context, Student student, AppUser me, Kitapcik k,
    {String? adres}) async {
  final nav = Navigator.of(context);
  if (!await (await KitapcikDepo.pdf(k.id)).exists()) {
    if (adres == null || !context.mounted) return;
    final oran = ValueNotifier<double?>(null);
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => PopScope(
        canPop: false,
        child: AlertDialog(
          title: const Text('ÖSYM\'den indiriliyor'),
          content: ValueListenableBuilder<double?>(
            valueListenable: oran,
            builder: (_, v, __) => Column(mainAxisSize: MainAxisSize.min, children: [
              Text(k.ad),
              const SizedBox(height: 12),
              LinearProgressIndicator(value: v),
            ]),
          ),
        ),
      ),
    );
    Object? hata;
    try {
      await KitapcikDepo.indir(k.id, adres, (v) => oran.value = v);
      await KitapcikDepo.kaydet(k);
    } catch (e) {
      hata = e;
    }
    nav.pop();
    if (hata != null) {
      if (context.mounted) {
        showInfo(
            context,
            'İndirilemedi. İnternetini denetle; olmazsa kitapçığı telefonun tarayıcısından '
            'indirip "Telefondan PDF seç" ile aç.');
      }
      return;
    }
  }
  final dosya = (await KitapcikDepo.pdf(k.id)).path;
  await nav.push(MaterialPageRoute(
      builder: (_) => KitapcikEkrani(student: student, me: me, kitapcik: k, dosya: dosya)));
}

/// Çıkmış soru kitapçıkları: ÖSYM'den indirilir ya da telefondan seçilir.
class KitapcikListesi extends StatefulWidget {
  const KitapcikListesi(
      {super.key,
      required this.student,
      required this.me,
      required this.sinav,
      required this.sayfalar});

  final Student student;
  final AppUser me;
  final String sinav;

  /// ÖSYM'nin liste sayfaları: ad, açıklama, adres.
  final List<(String, String, String)> sayfalar;

  @override
  State<KitapcikListesi> createState() => _KitapcikListesiState();
}

class _KitapcikListesiState extends State<KitapcikListesi> {
  Map<String, Kitapcik>? _inen;

  @override
  void initState() {
    super.initState();
    _yukle();
  }

  Future<void> _yukle() async {
    try {
      final l = await KitapcikDepo.hepsi();
      if (mounted) setState(() => _inen = {for (final k in l) k.id: k});
    } catch (e) {
      if (mounted) {
        setState(() => _inen = {});
        showError(context, e);
      }
    }
  }

  Future<void> _ac(Kitapcik k, {String? adres}) async {
    await kitapcikIndirAc(context, widget.student, widget.me, k, adres: adres);
    if (mounted) await _yukle();
  }

  Future<void> _telefondan() async {
    final f = await openFile(acceptedTypeGroups: const [
      XTypeGroup(label: 'PDF', extensions: ['pdf'], mimeTypes: ['application/pdf']),
    ]);
    if (f == null || !mounted) return;
    final ad = f.name.replaceFirst(RegExp(r'\.pdf$', caseSensitive: false), '');
    final k = Kitapcik(
        id: 'dosya-${DateTime.now().millisecondsSinceEpoch}',
        ad: ad.isEmpty ? 'Kitapçık' : ad,
        sinav: widget.sinav,
        bolumler: varsayilanBolumler(widget.sinav));
    final ok = await runSafe(context, () async {
      await KitapcikDepo.dosyadan(k.id, await f.readAsBytes());
      await KitapcikDepo.kaydet(k);
    });
    if (ok && mounted) await _ac(k);
  }

  Future<void> _sil(Kitapcik k) async {
    if (!await confirm(context,
        title: 'Kitapçığı sil',
        message: '${k.ad} ve işaretlemelerin bu telefondan silinsin mi? ÖSYM Sınavları\'na '
            'kaydettiğin sonuç kalır.',
        ok: 'Sil',
        destructive: true)) {
      return;
    }
    await KitapcikDepo.sil(k.id);
    await _yukle();
  }

  Widget _satir(String ad, Kitapcik? k, VoidCallback ac) {
    final cozulen = k == null ? 0 : k.cevap.expand((x) => x).where((x) => x != null).length;
    return ListTile(
      leading: Icon(
          k == null
              ? Icons.download_outlined
              : (k.sonuc.isEmpty ? Icons.picture_as_pdf_outlined : Icons.check_circle),
          color: k != null && k.sonuc.isNotEmpty ? Colors.green : null),
      title: Text(ad),
      subtitle: Text(k == null
          ? 'İndir ve çöz'
          : (k.sonuc.isNotEmpty
              ? k.sonuc
              : (cozulen == 0 ? 'Telefonda' : '$cozulen soru işaretlendi, sürdür'))),
      trailing: k == null
          ? const Icon(Icons.chevron_right)
          : IconButton(
              tooltip: 'Sil', icon: const Icon(Icons.delete_outline), onPressed: () => _sil(k)),
      onTap: ac,
    );
  }

  @override
  Widget build(BuildContext context) {
    final inen = _inen;
    final resmi = osymKitapciklari.where((k) => k.sinav == widget.sinav).toList();
    final idler = {for (final k in resmi) k.id};
    final digerleri = [
      for (final k in inen?.values ?? const <Kitapcik>[])
        if (k.sinav == widget.sinav && !idler.contains(k.id)) k,
    ];
    return Scaffold(
      appBar: AppBar(title: Text('Çıkmış ${widget.sinav} soruları')),
      body: inen == null
          ? const Loading()
          : ListView(
              padding: EdgeInsets.fromLTRB(
                  12, 8, 12, 24 + MediaQuery.viewPaddingOf(context).bottom),
              children: [
                const Text('Kitapçık ÖSYM\'nin sitesinden senin telefonuna iner ve burada açılır. '
                    'Bir kez indirince internet gerekmez.'),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  onPressed: _telefondan,
                  icon: const Icon(Icons.folder_open),
                  label: const Text('Telefondan PDF seç'),
                ),
                if (digerleri.isNotEmpty) ...[
                  const SectionTitle('Eklediklerim'),
                  Card(
                      child: Column(
                          children: [for (final k in digerleri) _satir(k.ad, k, () => _ac(k))])),
                ],
                if (resmi.isNotEmpty) ...[
                  SectionTitle('Tam kitapçıklar (${resmi.length})'),
                  Card(
                    child: Column(children: [
                      for (final r in resmi)
                        _satir(r.ad, inen[r.id],
                            () => _ac(inen[r.id] ?? Kitapcik.kayittan(r), adres: r.adres)),
                    ]),
                  ),
                ],
                const SectionTitle('ÖSYM sayfaları'),
                Card(
                  child: Column(children: [
                    for (final s in widget.sayfalar)
                      ListTile(
                        leading: const Icon(Icons.public),
                        title: Text(s.$1),
                        subtitle: Text(s.$2),
                        trailing: const Icon(Icons.open_in_new),
                        onTap: () => _sayfaAc(s),
                      ),
                  ]),
                ),
                const SizedBox(height: 8),
                Text(
                  'ÖSYM 2022\'den beri herkese soruların yaklaşık %10\'unu açıyor. Sayfalardaki '
                  'PDF bağlantısına dokununca kitapçık burada açılır.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
    );
  }

  Future<void> _sayfaAc((String, String, String) s) async {
    await Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => WebSayfa(
        baslik: s.$1,
        adres: s.$3,
        pdfAc: (c, adres) => webdenKitapcik(c, widget.student, widget.me, widget.sinav, adres),
      ),
    ));
    if (mounted) await _yukle();
  }
}

/// Web sayfasında dokunulan PDF bağlantısını kitapçık olarak açar.
Future<void> webdenKitapcik(
    BuildContext context, Student student, AppUser me, String sinav, String adres) async {
  for (final r in osymKitapciklari) {
    if (r.adres == adres) {
      Kitapcik? k;
      for (final x in await KitapcikDepo.hepsi()) {
        if (x.id == r.id) k = x;
      }
      if (context.mounted) {
        await kitapcikIndirAc(context, student, me, k ?? Kitapcik.kayittan(r), adres: adres);
      }
      return;
    }
  }
  final ad = Uri.decodeComponent(Uri.parse(adres).pathSegments.last)
      .replaceFirst(RegExp(r'\.pdf$', caseSensitive: false), '')
      .replaceAll('_', ' ');
  final id = 'web-${adres.codeUnits.fold<int>(7, (h, c) => (h * 31 + c) & 0x3fffffff)}';
  Kitapcik? k;
  for (final x in await KitapcikDepo.hepsi()) {
    if (x.id == id) k = x;
  }
  if (!context.mounted) return;
  await kitapcikIndirAc(context, student, me,
      k ?? Kitapcik(id: id, ad: ad, sinav: sinav, bolumler: varsayilanBolumler(sinav)),
      adres: adres);
}

/// Üstte kitapçık, altta işaretleme.
class KitapcikEkrani extends StatefulWidget {
  const KitapcikEkrani(
      {super.key,
      required this.student,
      required this.me,
      required this.kitapcik,
      required this.dosya});

  final Student student;
  final AppUser me;
  final Kitapcik kitapcik;
  final String dosya;

  @override
  State<KitapcikEkrani> createState() => _KitapcikEkraniState();
}

class _KitapcikEkraniState extends State<KitapcikEkrani> with WidgetsBindingObserver {
  Kitapcik get k => widget.kitapcik;
  PDFViewController? _pdf;
  final _saniye = ValueNotifier(0);
  Timer? _sayac;
  int _b = 0; // bölüm
  int _s = 0; // soru
  int _sayfaSayisi = 0;
  bool _anahtar = false; // cevap anahtarı giriliyor
  bool _okunuyor = false; // anahtar sayfadan okunuyor
  String? _hata;

  List<int?> get _liste => _anahtar ? k.anahtar[_b] : k.cevap[_b];

  @override
  void initState() {
    super.initState();
    _saniye.value = k.saniye;
    _ilkBos();
    WidgetsBinding.instance.addObserver(this);
    _baslat();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _sayac?.cancel();
    _kaydet();
    _saniye.dispose();
    super.dispose();
  }

  void _baslat() {
    _sayac?.cancel();
    if (_anahtar || k.sonuc.isNotEmpty) return;
    _sayac = Timer.periodic(const Duration(seconds: 1), (_) => _saniye.value++);
  }

  Future<void> _kaydet() {
    k.saniye = _saniye.value;
    return KitapcikDepo.kaydet(k).catchError((_) {});
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) {
      _sayac?.cancel();
      _kaydet();
    } else if (state == AppLifecycleState.resumed) {
      _baslat();
    }
  }

  /// Kalınan yer: ilk işaretsiz soru.
  void _ilkBos() {
    for (var b = 0; b < k.bolumler.length; b++) {
      final l = _anahtar ? k.anahtar[b] : k.cevap[b];
      final i = l.indexOf(null);
      if (i >= 0) {
        _b = b;
        _s = i;
        return;
      }
    }
    _b = 0;
    _s = 0;
  }

  void _isaretle(int? c) {
    setState(() {
      _liste[_s] = !_anahtar && c != null && _liste[_s] == c ? null : c;
      if (_liste[_s] != null || _anahtar) _ileri();
    });
    _kaydet();
  }

  void _ileri() {
    if (_s < k.bolumler[_b].soru - 1) {
      _s++;
    } else if (_b < k.bolumler.length - 1) {
      _b++;
      _s = 0;
    }
  }

  void _geri() {
    if (_s > 0) {
      _s--;
    } else if (_b > 0) {
      _b--;
      _s = k.bolumler[_b].soru - 1;
    }
  }

  void _anahtarModu(bool v) {
    setState(() {
      _anahtar = v;
      _ilkBos();
    });
    _baslat();
    if (v) _anahtarSayfasi();
  }

  void _anahtarSayfasi() {
    if (_sayfaSayisi == 0) return;
    final s = k.anahtarSayfa > 0 && k.anahtarSayfa <= _sayfaSayisi ? k.anahtarSayfa : _sayfaSayisi;
    _pdf?.setPage(s - 1);
  }

  /// Ekranda görünen anahtar sayfasını okur, okuyamadıklarını boş bırakır.
  Future<void> _sayfadanOku() async {
    final pdf = _pdf;
    if (pdf == null || _okunuyor) return;
    setState(() => _okunuyor = true);
    List<OkunanBolum> l = const [];
    var hata = false;
    try {
      final yol = '${(await getTemporaryDirectory()).path}/anahtar.png';
      l = await anahtarOku(await pdf.getScreenshot(yol), k.bolumler.length);
    } catch (_) {
      hata = true;
    }
    if (!mounted) return;
    setState(() => _okunuyor = false);
    if (l.isEmpty) {
      showInfo(
          context,
          hata
              ? 'Sayfa okunamadı. Anahtarı elle girebilirsin.'
              : 'Bu görüntüde anahtar bulunamadı. Anahtarın tamamı ekranda görünsün, sonra yeniden dene.');
      return;
    }
    // Sayfada bütün testler varsa baştan, yoksa seçili testten başlayarak doldurulur.
    final ilk = l.length == k.bolumler.length ? 0 : _b;
    final bos = <String>[];
    var okunan = 0, toplam = 0, tasan = false;
    setState(() {
      for (var i = 0; i < l.length && ilk + i < k.bolumler.length; i++) {
        final b = ilk + i, n = k.bolumler[b].soru;
        final eksik = <int>[];
        for (var q = 0; q < n; q++) {
          toplam++;
          final h = l[i].harfler[q];
          if (h != null) {
            k.anahtar[b][q] = h;
            okunan++;
          } else if (l[i].iptaller.contains(q)) {
            k.anahtar[b][q] = null;
            okunan++;
          } else {
            k.anahtar[b][q] = null;
            eksik.add(q + 1);
          }
        }
        if (l[i].harfler.keys.any((q) => q >= n)) tasan = true;
        if (eksik.isNotEmpty) bos.add('${k.bolumler[b].ad}: ${eksik.join(', ')}');
      }
      _ilkBos();
    });
    await _kaydet();
    if (!mounted) return;
    final bak = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('$toplam sorudan $okunan tanesi okundu'),
        content: SingleChildScrollView(
          child: Text([
            if (bos.isNotEmpty) 'Okunamayanlar (elle gir):\n${bos.join('\n')}',
            if (tasan)
              'Anahtarda, ayarlı olandan çok soru var. Sağ üstteki menüden "Soru sayısını düzelt"i '
                  'seç, sonra yeniden oku.',
            'Yanlış okumuş olabilir. Listeyi sayfadakiyle bir kez karşılaştır; yanlış olana '
                'dokunup doğrusunu seç.',
          ].join('\n\n')),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Kapat')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Listeyi aç')),
        ],
      ),
    );
    if (bak == true && mounted) await _soruListesi();
  }

  Future<void> _soruListesi() async {
    final cs = Theme.of(context).colorScheme;
    final secim = await showModalBottomSheet<(int, int)>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (ctx) => SafeArea(
        child: SizedBox(
          height: MediaQuery.sizeOf(ctx).height * 0.7,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            children: [
              for (var b = 0; b < k.bolumler.length; b++) ...[
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Text(k.bolumler[b].ad,
                      style: const TextStyle(fontWeight: FontWeight.w700)),
                ),
                Wrap(spacing: 6, runSpacing: 6, children: [
                  for (var i = 0; i < k.bolumler[b].soru; i++)
                    _kutu(cs, b, i, () => Navigator.pop(ctx, (b, i))),
                ]),
              ],
            ],
          ),
        ),
      ),
    );
    if (secim != null && mounted) {
      setState(() {
        _b = secim.$1;
        _s = secim.$2;
      });
    }
  }

  Widget _kutu(ColorScheme cs, int b, int i, VoidCallback dokun) {
    final c = _anahtar ? k.anahtar[b][i] : k.cevap[b][i];
    final a = k.anahtar[b][i];
    Color? renk = c == null ? null : cs.primaryContainer;
    if (!_anahtar && a != null) {
      renk = c == null ? null : (c == a ? Colors.green.shade200 : Colors.red.shade200);
    }
    return InkWell(
      onTap: dokun,
      child: Container(
        width: 46,
        height: 40,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: renk,
          border: Border.all(color: b == _b && i == _s ? cs.primary : cs.outlineVariant),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text('${i + 1}${c == null ? '' : ' ${'ABCDE'[c]}'}',
            style: TextStyle(fontSize: 12, color: renk == null ? null : Colors.black87)),
      ),
    );
  }

  Future<void> _soruSayilari() async {
    await openSheet<void>(
      context,
      StatefulBuilder(
        builder: (ctx, yenile) => SheetFrame(
          title: 'Bölümlerin soru sayısı',
          children: [
            const Text('Kitapçıktaki sayılar farklıysa düzelt.'),
            for (var b = 0; b < k.bolumler.length; b++)
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(k.bolumler[b].ad),
                trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                  for (final d in const [-10, -1])
                    TextButton(
                        onPressed: () => yenile(() => k.soruSayisi(b, k.bolumler[b].soru + d)),
                        child: Text('$d')),
                  Text('${k.bolumler[b].soru}',
                      style: const TextStyle(fontWeight: FontWeight.w800)),
                  for (final d in const [1, 10])
                    TextButton(
                        onPressed: () => yenile(() => k.soruSayisi(b, k.bolumler[b].soru + d)),
                        child: Text('+$d')),
                ]),
              ),
          ],
        ),
      ),
    );
    if (!mounted) return;
    setState(_ilkBos);
    await _kaydet();
  }

  Future<void> _bitir() async {
    if (!k.anahtarVar) {
      if (await confirm(context,
          title: 'Cevap anahtarı gerekli',
          message: 'Netini hesaplamak için kitapçığın sonundaki cevap anahtarını gir. '
              'Anahtar sayfası açılınca "Sayfadan oku"ya basman yeter. Açılsın mı?',
          ok: 'Anahtarı gir')) {
        _anahtarModu(true);
      }
      return;
    }
    final testler = k.testSonuclari();
    final d = [for (var b = 0; b < k.bolumler.length; b++) k.bolumSonucu(b)];
    final kaydet = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(k.ad),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (var b = 0; b < d.length; b++)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Text('${k.bolumler[b].ad}: ${d[b].d} D, ${d[b].y} Y, ${d[b].b} B • '
                    '${d[b].net(4).toStringAsFixed(2).replaceAll('.', ',')} net'),
              ),
            Text('Süre: ${_sure(_saniye.value)}'),
            const SizedBox(height: 6),
            const Text('Anahtarı girilmeyen sorular hesaba katılmadı. 4 yanlış 1 doğruyu götürür.',
                style: TextStyle(fontSize: 12)),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Kapat')),
          if (testler.isNotEmpty && osymTuru(k.sinav) != null)
            FilledButton(
                onPressed: () => Navigator.pop(ctx, true), child: const Text('Sonucu kaydet')),
        ],
      ),
    );
    if (kaydet != true || !mounted) return;
    final ok = await runSafe(
        context,
        () => OsymDb.kaydet(widget.student.id, widget.me,
            tur: k.sinav,
            ad: '${k.ad} (çıkmış)',
            tarih: DateTime.now(),
            resmi: false,
            kaynak: 'kitapcik',
            testler: testler,
            puanlar: const {},
            konuHata: const {}),
        success: 'Sonuç ÖSYM Sınavları sekmesine kaydedildi');
    if (!ok || !mounted) return;
    final dd = testler.values.fold(0, (s, t) => s + t.d), yy = testler.values.fold(0, (s, t) => s + t.y);
    setState(() => k.sonuc =
        '$dd D / $yy Y • ${(dd - yy / 4).toStringAsFixed(2).replaceAll('.', ',')} net');
    _sayac?.cancel();
    await _kaydet();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final secili = _liste[_s];
    final dogru = _anahtar ? null : k.anahtar[_b][_s];
    return Scaffold(
      appBar: AppBar(
        title: Text(k.ad, overflow: TextOverflow.ellipsis),
        actions: [
          Center(
            child: ValueListenableBuilder<int>(
                valueListenable: _saniye, builder: (_, v, __) => Text(_sure(v))),
          ),
          IconButton(
              tooltip: 'Soru listesi',
              icon: const Icon(Icons.grid_view),
              onPressed: _soruListesi),
          PopupMenuButton<String>(
            onSelected: (v) => switch (v) {
              'anahtar' => _anahtarModu(!_anahtar),
              'sayfa' => _anahtarSayfasi(),
              'sayi' => _soruSayilari(),
              _ => _bitir(),
            },
            itemBuilder: (_) => [
              PopupMenuItem(
                  value: 'anahtar',
                  child: Text(_anahtar ? 'Cevaplarıma dön' : 'Cevap anahtarını gir')),
              const PopupMenuItem(value: 'sayfa', child: Text('Anahtar sayfasını aç')),
              const PopupMenuItem(value: 'sayi', child: Text('Soru sayısını düzelt')),
              const PopupMenuItem(value: 'bitir', child: Text('Sonucu gör')),
            ],
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: _hata != null
                ? EmptyState(icon: Icons.error_outline, text: 'Kitapçık açılamadı.\n$_hata')
                : PDFView(
                    filePath: widget.dosya,
                    defaultPage: k.sayfa,
                    autoSpacing: false,
                    pageFling: false,
                    onRender: (n) => _sayfaSayisi = n ?? 0,
                    onViewCreated: (c) => _pdf = c,
                    onPageChanged: (s, n) {
                      _sayfaSayisi = n ?? _sayfaSayisi;
                      if (s != null && !_anahtar) k.sayfa = s;
                    },
                    onError: (e) {
                      if (mounted) setState(() => _hata = '$e');
                    },
                  ),
          ),
          Material(
            elevation: 8,
            color: _anahtar ? cs.tertiaryContainer : cs.surface,
            child: SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(4, 4, 4, 6),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        IconButton(
                            onPressed: () => setState(_geri),
                            icon: const Icon(Icons.chevron_left)),
                        Expanded(
                          child: Text(
                            '${_anahtar ? 'ANAHTAR • ' : ''}${k.bolumler[_b].ad} • '
                            'Soru ${_s + 1} / ${k.bolumler[_b].soru}'
                            '${dogru == null ? '' : ' • Doğrusu ${'ABCDE'[dogru]}'}',
                            textAlign: TextAlign.center,
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                        IconButton(
                            onPressed: () => setState(_ileri),
                            icon: const Icon(Icons.chevron_right)),
                      ],
                    ),
                    Row(
                      children: [
                        for (var c = 0; c < 5; c++)
                          Expanded(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 3),
                              child: secili == c
                                  ? FilledButton(
                                      style: FilledButton.styleFrom(padding: EdgeInsets.zero),
                                      onPressed: () => _isaretle(c),
                                      child: Text('ABCDE'[c]))
                                  : OutlinedButton(
                                      style: OutlinedButton.styleFrom(padding: EdgeInsets.zero),
                                      onPressed: () => _isaretle(c),
                                      child: Text('ABCDE'[c])),
                            ),
                          ),
                        if (_anahtar)
                          TextButton(
                              onPressed: () => _isaretle(null), child: const Text('İptal soru'))
                        else
                          TextButton(onPressed: _bitir, child: const Text('Bitir')),
                      ],
                    ),
                    if (_anahtar) ...[
                      const SizedBox(height: 4),
                      Row(children: [
                        Expanded(
                          child: FilledButton.tonalIcon(
                              onPressed: _okunuyor ? null : _sayfadanOku,
                              icon: const Icon(Icons.document_scanner_outlined),
                              label: Text(_okunuyor ? 'Okunuyor…' : 'Sayfadan oku')),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: TextButton.icon(
                              onPressed: () => _anahtarModu(false),
                              icon: const Icon(Icons.done),
                              label: const Text('Anahtar tamam')),
                        ),
                      ]),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
