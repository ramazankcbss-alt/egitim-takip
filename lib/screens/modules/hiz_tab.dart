import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../lgs.dart';
import '../../models.dart';
import '../../services/hiz_calismasi.dart';
import '../../services/koc_notlari.dart' show KocAktarici;
import '../../services/notifications.dart';
import '../../services/takip_db.dart';
import '../../widgets/common.dart';
import '../../widgets/dyb_giris.dart';
import '../../widgets/grafik.dart';

const _mavi = Color(0xFF1565C0);
const _bosHedef = 5;

/// HIZ ÇALIŞMASI: süreli test, sayısal provası, boş soru takibi
class HizTab extends StatefulWidget {
  const HizTab({super.key, required this.student, required this.me});

  final Student student;
  final AppUser me;

  @override
  State<HizTab> createState() => _HizTabState();
}

class _HizTabState extends State<HizTab> {
  String get sid => widget.student.id;
  final _bugun = today();
  late final LiveValue<List<LgsDeneme>> _denemeler = LiveValue(TakipDb.denemeler(sid));
  late final LiveValue<List<HizTesti>> _testler = LiveValue(HizDb.testler(sid));
  late final LiveValue<Map<String, dynamic>> _gun = LiveValue(HizDb.gun(sid, _bugun));
  late final LiveValue<Map<String, dynamic>> _teshis = LiveValue(HizDb.teshis(sid));

  @override
  void dispose() {
    _denemeler.dispose();
    _testler.dispose();
    _gun.dispose();
    _teshis.dispose();
    super.dispose();
  }

  int _hedef(String ders) => hedefDakika(_testler.value ?? const [], ders, DateTime.now());

  Future<void> _testBaslat() async {
    final ders = await showDialog<String>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: const Text('Hangi ders?'),
        children: [
          for (final d in const ['Matematik', 'Fen Bilimleri'])
            SimpleDialogOption(
              onPressed: () => Navigator.pop(ctx, d),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Text('$d  •  hedef ${_hedef(d)} dakika'),
              ),
            ),
        ],
      ),
    );
    if (ders == null || !mounted) return;
    await Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => HizTestEkrani(
          student: widget.student, me: widget.me, ders: ders, hedefDk: _hedef(ders)),
    ));
  }

  Future<void> _teshisGir(int bos) async {
    final b = TextEditingController(text: bos > 0 ? '$bos' : '');
    final c = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Boş soru denemesi'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          const Text('Son denemede boş bıraktığın Matematik sorularını evde süre '
              'tutmadan çöz, sonra buraya yaz.'),
          const SizedBox(height: 12),
          for (final (k, ad) in [(b, 'Kaç soru boştu?'), (c, 'Kaçını doğru çözdün?')]) ...[
            TextField(
              controller: k,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: InputDecoration(labelText: ad, border: const OutlineInputBorder()),
            ),
            const SizedBox(height: 10),
          ],
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Vazgeç')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Kaydet')),
        ],
      ),
    );
    final x = parseInt(b.text), y = parseInt(c.text);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      b.dispose();
      c.dispose();
    });
    if (ok != true || !mounted) return;
    if (x == null || y == null || x < 1 || x > 20 || y > x) {
      showInfo(context, 'Boş sayısı 1-20 arasında, çözülen de bundan fazla olmamalı.');
      return;
    }
    await runSafe(context, () => HizDb.teshisKaydet(sid, widget.me, x, y), success: 'Kaydedildi.');
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([_denemeler, _testler, _gun, _teshis]),
      builder: (context, _) {
        final hata = _testler.error ?? _denemeler.error;
        if (hata != null) return EmptyState(icon: Icons.error_outline, text: errorText(hata));
        if (_testler.loading || _denemeler.loading) return const Loading();
        final testler = _testler.value!;
        final bugunTest = testler.any((t) => DateUtils.isSameDay(t.tarih, _bugun));
        final defter = <String>[
          for (final t in testler.take(5))
            if (t.yavas.isNotEmpty) '${fmtShort(t.tarih)} ${t.ders}: ${t.yavas.join(', ')}. soru',
        ];
        return ListView(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 32),
          children: [
            ..._boslar(_denemeler.value!),
            const SectionTitle('Bugün (35-40 dakika)'),
            Card(
              margin: EdgeInsets.zero,
              child: Column(children: [
                _isaret('islem', 'İşlem hızı • 5 dk',
                    'Çarpım tablosu, kareler, üslü ve köklü sayılar'),
                ListTile(
                  leading: Icon(bugunTest ? Icons.check_circle : Icons.timer_outlined,
                      color: bugunTest ? Colors.green : _mavi),
                  title: const Text('Süreli mini test'),
                  subtitle: Text('10 yeni nesil soru • hedef ${_hedef('Matematik')} dakika'),
                  trailing: FilledButton(
                      onPressed: _testBaslat, child: Text(bugunTest ? 'Bir daha' : 'Başlat')),
                ),
                _isaret(
                    'defter',
                    'Yavaş soru defteri • 10-15 dk',
                    defter.isEmpty
                        ? '3 dakikayı geçen soruları ertesi gün yeniden çöz.'
                        : 'Yeniden çözülecekler:\n${defter.join('\n')}'),
              ]),
            ),
            const SectionTitle('Haftada bir'),
            Card(
              margin: EdgeInsets.zero,
              child: ListTile(
                leading: const Icon(Icons.hourglass_top, color: _mavi),
                title: Text('Sayısal prova • $provaToplamDk dakika'),
                subtitle: Text(provaTurlari.map((t) => '${t.$1} ${t.$2} dk').join(' → ')),
                trailing: FilledButton(
                  onPressed: () => Navigator.of(context)
                      .push(MaterialPageRoute<void>(builder: (_) => const ProvaEkrani())),
                  child: const Text('Başlat'),
                ),
              ),
            ),
            if (testler.isNotEmpty) const SectionTitle('Süreli testler'),
            for (final t in testler.take(30)) _testKarti(t),
          ],
        );
      },
    );
  }

  Widget _isaret(String alan, String baslik, String alt) => CheckboxListTile(
        value: _gun.value?[alan] == true,
        controlAffinity: ListTileControlAffinity.leading,
        title: Text(baslik),
        subtitle: Text(alt),
        onChanged: (v) => runSafe(
            context, () => HizDb.gunIsaretle(sid, widget.me, _bugun, alan, v ?? false)),
      );

  List<Widget> _boslar(List<LgsDeneme> hepsi) {
    final l =
        hepsi.where((d) => d.dersler['Matematik'] != null).take(8).toList().reversed.toList();
    if (l.isEmpty) {
      return const [
        Card(
          margin: EdgeInsets.zero,
          child: Padding(
            padding: EdgeInsets.all(16),
            child: Text('LGS denemesi eklenince Matematikte boş bırakılan sorular burada izlenir.'),
          ),
        ),
      ];
    }
    final son = l.last.dersler['Matematik']!;
    final once = l.length > 1 ? l[l.length - 2].dersler['Matematik']! : null;
    final acele = once != null && son.b < once.b && son.y >= once.y + 3;
    final bos = parseInt('${_teshis.value?['bos'] ?? ''}') ?? 0;
    final coz = parseInt('${_teshis.value?['cozulen'] ?? ''}') ?? 0;
    final yorum = acele
        ? 'Boşlar azaldı ama yanlışlar arttı: biraz yavaşla, önce doğruluğu koru.'
        : (son.b <= _bosHedef
            ? 'Hedefe ulaşıldı. Bu hızı koru.'
            : 'Hedef: boş soruyu $_bosHedef\'e indirmek.');
    return [
      Card(
        margin: EdgeInsets.zero,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Son denemede Matematikte ${son.b} boş',
                style: Theme.of(context)
                    .textTheme
                    .titleMedium
                    ?.copyWith(fontWeight: FontWeight.w800, color: _mavi)),
            const SizedBox(height: 4),
            Text(yorum),
            if (l.length > 1) ...[
              const SizedBox(height: 10),
              CizgiGrafik(
                degerler: [for (final d in l) d.dersler['Matematik']!.b.toDouble()],
                etiketler: [for (final d in l) fmtShort(d.tarih)],
                hedef: _bosHedef.toDouble(),
                renk: _mavi,
                yukseklik: 150,
              ),
            ],
          ]),
        ),
      ),
      const SizedBox(height: 8),
      Card(
        margin: EdgeInsets.zero,
        child: ListTile(
          leading: const Icon(Icons.help_outline),
          title: Text(bos == 0
              ? 'Sorun süre mi, konu mu?'
              : (sorunSureMi(bos, coz) ? 'Sorun süre' : 'Konu eksiği de var')),
          subtitle: Text(bos == 0
              ? 'Boş bırakılan soruları evde süresiz çöz, sonucu yaz.'
              : 'Süresiz denemede $bos boş sorunun $coz tanesi çözüldü. '
                  '${sorunSureMi(bos, coz) ? 'Hız çalışması yeterli.' : 'Çözülemeyen konular önce tamamlanmalı.'}'),
          trailing: TextButton(
              onPressed: () => _teshisGir(son.b), child: Text(bos == 0 ? 'Gir' : 'Yenile')),
        ),
      ),
    ];
  }

  Widget _testKarti(HizTesti t) => Card(
        child: ListTile(
          leading: Icon(t.yetisti ? Icons.check_circle_outline : Icons.timelapse,
              color: t.yetisti ? Colors.green : Colors.orange),
          title: Text('${t.ders} • ${dakikaSaniye(t.sureSn)} (hedef ${t.hedefDk} dk)'),
          subtitle: Text('${fmtDate(t.tarih)} • ${t.sonuc.d} doğru, ${t.sonuc.y} yanlış, '
              '${t.sonuc.b} boş${t.yavas.isEmpty ? '' : '\nYavaş sorular: ${t.yavas.join(', ')}'}'),
          trailing: widget.me.role.isAdult || t.createdBy == widget.me.uid
              ? IconButton(
                  tooltip: 'Sil',
                  icon: const Icon(Icons.delete_outline),
                  onPressed: () async {
                    final ok = await confirm(context,
                        title: 'Testi sil',
                        message: 'Bu test silinsin mi?',
                        ok: 'Sil',
                        destructive: true);
                    if (ok && mounted) await runSafe(context, () => HizDb.testSil(sid, t.id));
                  },
                )
              : null,
        ),
      );
}

/// 10 soruluk süreli test. Süreyi öğrenci kendisi tutar.
class HizTestEkrani extends StatefulWidget {
  const HizTestEkrani(
      {super.key,
      required this.student,
      required this.me,
      required this.ders,
      required this.hedefDk});

  final Student student;
  final AppUser me;
  final String ders;
  final int hedefDk;

  @override
  State<HizTestEkrani> createState() => _HizTestEkraniState();
}

class _HizTestEkraniState extends State<HizTestEkrani> {
  DateTime? _basla;
  DateTime? _soruBasi;
  int _soru = 1;
  int? _sureSn;
  bool _mesgul = false;
  final _yavas = <int>[];
  final _dyb = DybDenetleyici();
  Timer? _saat;

  int get _gecen => _basla == null ? 0 : DateTime.now().difference(_basla!).inSeconds;

  void _baslat() {
    KocAktarici.ekranAcik(true);
    setState(() => _basla = _soruBasi = DateTime.now());
    _saat = Timer.periodic(const Duration(seconds: 1), (_) => setState(() {}));
  }

  void _soruBitti() {
    if (DateTime.now().difference(_soruBasi!).inSeconds > 180) _yavas.add(_soru);
    if (_soru >= hizSoru) {
      _bitir();
    } else {
      setState(() {
        _soru++;
        _soruBasi = DateTime.now();
      });
    }
  }

  void _bitir() {
    _saat?.cancel();
    KocAktarici.ekranAcik(false);
    HapticFeedback.mediumImpact();
    setState(() => _sureSn = _gecen);
  }

  Future<void> _kaydet() async {
    final s = _dyb.deger;
    if (s.toplam != hizSoru) {
      showInfo(context, 'Doğru, yanlış ve boş toplamı $hizSoru olmalı (şu an ${s.toplam}).');
      return;
    }
    setState(() => _mesgul = true);
    final sid = widget.student.id;
    final ok = await runSafe(context, () async {
      await HizDb.testKaydet(
          sid,
          widget.me,
          HizTesti(
              id: '',
              tarih: DateTime.now(),
              ders: widget.ders,
              sureSn: _sureSn!,
              hedefDk: widget.hedefDk,
              sonuc: s,
              yavas: _yavas));
      // Çözülen sorular Soru Takibi'nde de sayılsın
      await TakipDb.soruKaydet(sid, widget.me,
          tur: 'karma',
          tarih: DateTime.now(),
          dersler: {widget.ders: s},
          sure: (_sureSn! / 60).ceil(),
          not: 'Süreli hız testi');
    }, success: 'Test kaydedildi.');
    if (!mounted) return;
    if (ok) {
      Navigator.pop(context);
    } else {
      setState(() => _mesgul = false);
    }
  }

  @override
  void dispose() {
    _saat?.cancel();
    KocAktarici.ekranAcik(false);
    _dyb.dispose();
    super.dispose();
  }

  Widget _giris(BuildContext context) =>
      Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text('Hedef: ${widget.hedefDk} dakika', style: Theme.of(context).textTheme.headlineSmall),
        const SizedBox(height: 12),
        const Text('• Önce soru cümlesini oku, sonra metne dön.\n'
            '• Gereken bilgilerin altını çiz.\n'
            '• 1 dakikada yolu göremezsen işaretle ve geç.\n'
            '• Her sorudan sonra "Soru bitti"ye bas; yavaş sorular kendiliğinden not edilir.'),
        const Spacer(),
        FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(56)),
            onPressed: _baslat,
            child: const Text('Başla')),
      ]);

  Widget _sayac(BuildContext context) {
    final kalan = widget.hedefDk * 60 - _gecen;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      const Spacer(),
      Text(kalan >= 0 ? dakikaSaniye(kalan) : '+${dakikaSaniye(-kalan)}',
          textAlign: TextAlign.center,
          style: TextStyle(
              fontSize: 72,
              fontWeight: FontWeight.w800,
              color: kalan >= 0 ? _mavi : Colors.orange.shade800)),
      Text(kalan >= 0 ? 'kaldı' : 'hedefi geçti, bitirmeye devam et', textAlign: TextAlign.center),
      const SizedBox(height: 24),
      Text('$_soru. soru',
          textAlign: TextAlign.center, style: Theme.of(context).textTheme.headlineSmall),
      const Spacer(),
      FilledButton(
          style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(64)),
          onPressed: _soruBitti,
          child: Text(_soru < hizSoru ? 'Soru bitti' : 'Son soru bitti')),
      const SizedBox(height: 8),
      TextButton(onPressed: _bitir, child: const Text('Testi bitir')),
    ]);
  }

  Widget _sonuc(BuildContext context) => ListView(children: [
        Text('Süre: ${dakikaSaniye(_sureSn!)}', style: Theme.of(context).textTheme.headlineSmall),
        Text(_sureSn! <= widget.hedefDk * 60
            ? 'Hedef sürede bitirdin.'
            : 'Hedef ${widget.hedefDk} dakikaydı. Acele etme, düzenli çalıştıkça kısalır.'),
        if (_yavas.isNotEmpty) ...[
          const SizedBox(height: 8),
          Text('Yavaş sorular: ${_yavas.join(', ')}. Yarın yeniden çöz.'),
        ],
        const SizedBox(height: 20),
        DybAlanlari(denetleyici: _dyb),
        const SizedBox(height: 20),
        FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
            onPressed: _mesgul ? null : _kaydet,
            child: const Text('Kaydet')),
      ]);

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text('${widget.ders} • $hizSoru soru')),
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: _basla == null
                ? _giris(context)
                : (_sureSn == null ? _sayac(context) : _sonuc(context)),
          ),
        ),
      );
}

/// 80 dakikalık sayısal bölüm provası: tur değişimlerini haber verir.
class ProvaEkrani extends StatefulWidget {
  const ProvaEkrani({super.key});

  @override
  State<ProvaEkrani> createState() => _ProvaEkraniState();
}

class _ProvaEkraniState extends State<ProvaEkrani> {
  DateTime? _basla;
  int _tur = 0;
  Timer? _saat;

  int get _gecen => _basla == null ? 0 : DateTime.now().difference(_basla!).inSeconds;

  void _baslat() {
    KocAktarici.ekranAcik(true);
    setState(() => _basla = DateTime.now());
    _saat = Timer.periodic(const Duration(seconds: 1), (_) => _tik());
  }

  void _tik() {
    final t = provaDurumu(_gecen).$1;
    if (t != _tur) {
      _tur = t;
      final bitti = t >= provaTurlari.length;
      HapticFeedback.vibrate();
      SystemSound.play(SystemSoundType.alert);
      Bildirim.goster(Bildirim.kimlik('prova'), bitti ? 'Süre bitti' : provaTurlari[t].$1,
          bitti ? 'Sayısal prova tamamlandı.' : provaTurlari[t].$3);
      if (bitti) {
        _saat?.cancel();
        KocAktarici.ekranAcik(false);
      }
    }
    setState(() {});
  }

  @override
  void dispose() {
    _saat?.cancel();
    KocAktarici.ekranAcik(false);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final (tur, kalan) = provaDurumu(_gecen);
    final bitti = tur >= provaTurlari.length;
    final basladi = _basla != null;
    return PopScope(
      canPop: !basladi || bitti,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        final nav = Navigator.of(context);
        final ok = await confirm(context,
            title: 'Provayı bırak', message: 'Süre sıfırlanacak. Çıkılsın mı?', ok: 'Çık');
        if (ok) nav.pop();
      },
      child: Scaffold(
        appBar: AppBar(title: const Text('Sayısal prova')),
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              if (basladi) ...[
                Text(bitti ? 'Bitti' : provaTurlari[tur].$1,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.headlineSmall),
                Text(dakikaSaniye(kalan),
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                        fontSize: 72, fontWeight: FontWeight.w800, color: _mavi)),
                Text(
                    bitti
                        ? 'Sonucu LGS Deneme sekmesinden ekle; boş soruları yarın süresiz çöz.'
                        : provaTurlari[tur].$3,
                    textAlign: TextAlign.center),
                const SizedBox(height: 8),
                if (!bitti)
                  Text('Toplam kalan: ${dakikaSaniye(provaToplamDk * 60 - _gecen)}',
                      textAlign: TextAlign.center),
                const SizedBox(height: 20),
              ] else
                const Padding(
                  padding: EdgeInsets.only(bottom: 16),
                  child: Text('20 Fen ve 20 Matematik sorusu hazırla. Ara verme; telefon '
                      'yalnızca saat olarak masada dursun.'),
                ),
              for (final (i, t) in provaTurlari.indexed)
                ListTile(
                  leading: Icon(
                      basladi && i < tur
                          ? Icons.check_circle
                          : (basladi && i == tur ? Icons.play_circle : Icons.radio_button_unchecked),
                      color: _mavi),
                  title: Text('${t.$1} • ${t.$2} dk'),
                  subtitle: Text(t.$3),
                ),
              if (!basladi)
                Padding(
                  padding: const EdgeInsets.only(top: 16),
                  child: FilledButton(
                      style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(56)),
                      onPressed: _baslat,
                      child: const Text('Başla')),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
