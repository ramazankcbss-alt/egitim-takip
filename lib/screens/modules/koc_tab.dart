import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../lgs.dart';
import '../../models.dart';
import '../../services/db.dart';
import '../../services/kitap_katalog.dart';
import '../../services/koc_notlari.dart';
import '../../services/takip_db.dart';
import '../../widgets/common.dart';

const _mor = Color(0xFF6A1B9A);

/// Metinde adı geçen LGS dersleri.
List<LgsDers> metindekiDersler(String metin) {
  final k = KitapKatalog.kelimelereAyir(metin).join(' ');
  bool geciyor(LgsDers d) => switch (d.ad) {
        'Türkçe' => k.contains('turkce') || k.contains('paragraf') || k.contains('deyim'),
        'Matematik' => k.contains('matematik'),
        'Fen Bilimleri' => k.contains('fen bilim') || k.contains('fen ders'),
        'İngilizce' => k.contains('ingilizce'),
        'Din Kültürü' => k.contains('din kultur'),
        _ => k.contains('inkilap'),
      };
  return lgsDersler.where(geciyor).toList();
}

/// KOÇ: hafta hafta plan, ödev, analiz ve öneriler tek sayfada.
class KocTab extends StatefulWidget {
  const KocTab({super.key, required this.student, required this.me});

  final Student student;
  final AppUser me;

  @override
  State<KocTab> createState() => _KocTabState();
}

class _KocTabState extends State<KocTab> with WidgetsBindingObserver {
  String get sid => widget.student.id;
  String get _koc => widget.student.kocAdi;
  String get _grup => widget.student.kocGrup;
  bool get _veli => widget.student.isParent(widget.me.uid);
  late final LiveValue<List<KocNotu>> _notlar = LiveValue(KocDb.notlar(sid));
  late final LiveValue<List<LgsDeneme>> _denemeler = LiveValue(TakipDb.denemeler(sid));
  late final LiveValue<List<Homework>> _odevler = LiveValue(Db.homeworks(sid));
  late DateTime _hafta = _buHafta;
  late LiveValue<HaftalikPlan?> _haftaPlani = _planAc();

  /// Pazar günü yeni haftanın ödevi geldiği için o gün de içinde bulunulan hafta açılır.
  static DateTime get _buHafta => haftaBasi(DateTime.now());

  LiveValue<HaftalikPlan?> _planAc() =>
      LiveValue(TakipDb.plan(widget.student.id, haftaAnahtari(_hafta)));

  void _haftaSec(DateTime h) {
    final eski = _haftaPlani;
    setState(() {
      _hafta = h;
      _haftaPlani = _planAc();
    });
    WidgetsBinding.instance.addPostFrameCallback((_) => eski.dispose());
  }

  DateTime _kaydir(DateTime h, int gun) => DateTime(h.year, h.month, h.day + gun);

  /// Seçili haftanın son günü; geçmiş haftaysa bu haftanınki.
  DateTime get _sonGun => _kaydir(_hafta.isBefore(_buHafta) ? _buHafta : _hafta, 6);

  bool _izin = false;
  String _gonderen = '';
  String _ayarOgrenci = '';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _durumOku();
    if (_veli) KocAktarici.yenidenIsle(widget.student, widget.me);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _notlar.dispose();
    _denemeler.dispose();
    _odevler.dispose();
    _haftaPlani.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _durumOku();
  }

  Future<void> _durumOku() async {
    if (!KocAktarici.okumaVar) return;
    final izin = await KocAktarici.izinVar();
    final (g, _, o) = await KocAktarici.ayar();
    if (!mounted) return;
    setState(() {
      _izin = izin;
      _gonderen = g;
      _ayarOgrenci = o;
    });
  }

  bool get _acik => _izin && _gonderen.isNotEmpty && _ayarOgrenci == sid;

  Future<void> _adDegistir() async {
    final c = TextEditingController(text: _koc);
    final g = TextEditingController(text: _grup);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Koç ve WhatsApp grubu'),
        content: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            TextField(
              controller: c,
              maxLength: 40,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                labelText: 'Koçun adı',
                helperText: 'Sekmenin adı bu olur. Rehberdeki adıyla aynı yazın.',
                helperMaxLines: 2,
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: g,
              maxLength: 60,
              decoration: const InputDecoration(
                labelText: 'Ödevlerin yazıldığı grup (isteğe bağlı)',
                helperText: 'Grubun adını aynen yazın. Ödevler Ödevler bölümüne eklenir.',
                helperMaxLines: 2,
                border: OutlineInputBorder(),
              ),
            ),
          ]),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Vazgeç')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Kaydet')),
        ],
      ),
    );
    final ad = c.text.trim(), grup = g.text.trim();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      c.dispose();
      g.dispose();
    });
    if (ok != true || ad.isEmpty) return;
    if (_ayarOgrenci == sid && _gonderen.isNotEmpty) {
      await KocAktarici.ayarla(ad, grup, sid);
      await _durumOku();
    }
    if (!mounted) return;
    await runSafe(
        context, () => Db.updateStudentAyarlar(sid, {'kocAdi': ad, 'kocGrup': grup}));
  }

  Future<void> _ac() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: const Icon(Icons.mark_chat_read_outlined, size: 36),
        title: const Text('Koç mesajlarını otomatik oku'),
        content: SingleChildScrollView(
          child: Text('Uygulama, WhatsApp bildirimlerinden yalnızca "$_koc" kişisinin koçluk '
              'mesajlarını${_grup.isEmpty ? '' : ' ve "$_grup" grubunun mesajlarını'} alır. Diğer mesajlarınız kaydedilmez.\n\n'
              'Açılacak listede "Eğitim Takip"i bulup izin verin.\n\n'
              'Düğme soluksa ya da "Kısıtlanmış ayar" uyarısı çıkarsa: buradaki '
              '"Uygulama bilgisi"ne girin, sağ üstteki ⋮ menüsünden '
              '"Kısıtlanmış ayarlara izin ver"i seçin, sonra tekrar deneyin.'),
        ),
        actions: [
          const TextButton(
              onPressed: KocAktarici.uygulamaBilgisi, child: Text('Uygulama bilgisi')),
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Vazgeç')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Devam')),
        ],
      ),
    );
    if (ok != true) return;
    await KocAktarici.ayarla(_koc, _grup, sid);
    if (!_izin) await KocAktarici.izinAc();
    await _durumOku();
  }

  Future<void> _kapat() async {
    await KocAktarici.ayarla('', '', '');
    await _durumOku();
  }

  Future<void> _yapistir() async {
    final pano = await Clipboard.getData(Clipboard.kTextPlain);
    if (!mounted) return;
    final c = TextEditingController(text: pano?.text ?? '');
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Koçun mesajını ekle'),
        content: SizedBox(
          width: 400,
          child: TextField(
            controller: c,
            minLines: 5,
            maxLines: 10,
            decoration: const InputDecoration(
              hintText: 'WhatsApp\'ta mesaja uzun basıp kopyalayın, buraya yapıştırın.',
              border: OutlineInputBorder(),
            ),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Vazgeç')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Ekle')),
        ],
      ),
    );
    final metin = c.text;
    WidgetsBinding.instance.addPostFrameCallback((_) => c.dispose());
    if (ok != true || metin.trim().isEmpty || !mounted) return;
    var tarih = DateTime.now();
    final parcalar = sohbetAyir(metin);
    // Koçluk analizi değilse sınıf grubunun ödevi / duyurusu sayılır
    final grup = parcalar.isEmpty
        ? grupMesajiMi(metin, widget.student.name)
        : parcalar.every((p) => grupMesajiMi(p.$2, widget.student.name));
    if (parcalar.isEmpty) {
      if (grup && grupMesajiCoz(metin, ad: widget.student.name) == null) {
        showInfo(context, 'Bu mesajda ${widget.student.name} için eklenecek bir şey bulunamadı.');
        return;
      }
      final t = await showDatePicker(
        context: context,
        helpText: 'Mesaj hangi gün geldi?',
        initialDate: today(),
        firstDate: today().subtract(const Duration(days: 400)),
        lastDate: today(),
      );
      if (t == null || !mounted) return;
      tarih = DateUtils.isSameDay(t, tarih) ? tarih : t.add(const Duration(hours: 12));
    }
    await runSafe(context, () async {
      final (bulunan, eklenen) = await KocAktarici.metinEkle(widget.me, sid, metin, tarih,
          grup: grup, ad: widget.student.name);
      if (mounted) {
        showInfo(
            context,
            bulunan == 0
                ? 'Eklenecek mesaj bulunamadı.'
                : (eklenen == 0 ? 'Bu mesaj zaten ekli.' : '$eklenen not eklendi.'));
      }
    });
  }

  String _baslik(String m) => kocOdevBasligi(m);

  Future<void> _odevYap(String madde) async {
    final pazar = _sonGun;
    final d = metindekiDersler(madde);
    final ok = await confirm(context,
        title: 'Ödevlere ekle', message: '$madde\n\nSon gün: ${fmtDate(pazar)}', ok: 'Ekle');
    if (!ok || !mounted) return;
    await runSafe(
        context,
        () => Db.addHomework(sid, widget.me,
            title: _baslik(madde),
            subject: d.length == 1 ? d.first.ad : 'Genel / Karma',
            description: _aciklama(madde),
            dueDate: pazar),
        success: 'Ödevlere eklendi.');
  }

  String _aciklama(String m) => kocOdevMetni(m);

  Future<void> _hepsiniOdevYap(List<String> maddeler) async {
    final pazar = _sonGun;
    final ok = await confirm(context,
        title: 'Hepsini ödevlere ekle',
        message: '${maddeler.length} ödev eklenecek.\nSon gün: ${fmtDate(pazar)}',
        ok: 'Ekle');
    if (!ok || !mounted) return;
    await runSafe(context, () async {
      for (final m in maddeler) {
        final d = metindekiDersler(m);
        await Db.addHomework(sid, widget.me,
            title: _baslik(m),
            subject: d.isEmpty ? 'Genel / Karma' : d.first.ad,
            description: _aciklama(m),
            dueDate: pazar);
      }
    }, success: '${maddeler.length} ödev eklendi.');
  }

  Widget _maddeSatiri(int i, String m, List<Homework> odevler) => ListTile(
        dense: true,
        leading: CircleAvatar(
            radius: 13,
            backgroundColor: _mor.withValues(alpha: 0.12),
            child: Text('${i + 1}', style: const TextStyle(fontSize: 12, color: _mor))),
        title: Text(m, style: const TextStyle(fontSize: 14)),
        trailing: odevler.any((h) => !h.done && h.title == _baslik(m))
            ? const Padding(
                padding: EdgeInsets.all(12), child: Icon(Icons.task_alt, color: Colors.green))
            : IconButton(
                tooltip: 'Ödevlere ekle',
                icon: const Icon(Icons.add_task),
                onPressed: () => _odevYap(m)),
      );

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: Listenable.merge([_notlar, _denemeler, _odevler, _haftaPlani]),
        builder: (context, _) {
          if (_notlar.error != null) {
            return EmptyState(icon: Icons.error_outline, text: errorText(_notlar.error!));
          }
          if (_notlar.loading) return const Loading();
          final l = _notlar.value!;
          final hafta = l.where((n) => n.hafta == _hafta).toList();
          final analizler = l.where((n) => n.tur == 'analiz').toList();
          final odevler = [
            for (final h in _odevler.value ?? const <Homework>[])
              if (h.description.startsWith(kocOdevAciklama)) h,
          ];
          // Haftanın ödevleri; bu haftada gecikmiş ve bitmemiş olanlar da görünür
          final haftaOdevi = odevler.where((h) {
            final d = h.dueDate;
            if (d == null) return _hafta == _buHafta;
            final w = haftaBasi(d);
            return w == _hafta || (_hafta == _buHafta && !h.done && w.isBefore(_hafta));
          }).toList();
          // Aynı metin haftada kaç kez gönderilirse gönderilsin bir kez gösterilir
          final eklenmemis = <String>{
            for (final n in hafta)
              if (n.tur == 'liste' && n.surum >= 2)
                for (final m in n.maddeler)
                  if (!odevler.any((h) => h.title == _baslik(m))) m,
          }.toList();
          final duyurular = <String>{
            for (final n in hafta)
              if (n.tur == 'duyuru' && n.surum >= 2) ...n.maddeler,
          }.toList();
          final kontroller = <(String, DateTime)>[
            for (final n in hafta)
              if (n.tur == 'kontrol')
                for (final m in n.maddeler) (m, n.tarih),
          ];
          final mesajlar = hafta
              .where((n) => !const ['liste', 'duyuru', 'kontrol', 'plan'].contains(n.tur))
              .toList();
          final plan = _haftaPlani.value;
          final planVar = plan != null && plan.toplamDakika > 0;
          KocNotu? dolu;
          for (final n in l) {
            if (n.hafta != _hafta) {
              dolu = n;
              break;
            }
          }
          return ListView(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 32),
            children: [
              Card(
                margin: EdgeInsets.zero,
                color: _mor,
                child: ListTile(
                  leading: const Icon(Icons.support_agent, color: Colors.white, size: 34),
                  title: Text(_koc.isEmpty ? 'Eğitim koçu' : _koc,
                      style: const TextStyle(
                          color: Colors.white, fontSize: 18, fontWeight: FontWeight.w800)),
                  subtitle: Text(
                      _koc.isEmpty && _veli
                          ? 'Koçun adını yazmak için kaleme dokunun.'
                          : '${analizler.length} haftalık analiz',
                      style: const TextStyle(color: Colors.white70)),
                  trailing: _veli
                      ? IconButton(
                          tooltip: 'Koçun adı',
                          icon: const Icon(Icons.edit, color: Colors.white),
                          onPressed: _adDegistir)
                      : null,
                ),
              ),
              if (_veli && KocAktarici.okumaVar && _koc.isNotEmpty) ...[
                const SizedBox(height: 8),
                _whatsappKarti(),
              ],
              if (widget.me.role.isAdult) ...[
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48)),
                  onPressed: _yapistir,
                  icon: const Icon(Icons.content_paste),
                  label: const Text('Kopyaladığım mesajı ekle'),
                ),
              ],
              if (l.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 24),
                  child: Text(
                    widget.me.role.isAdult
                        ? 'Henüz koç notu yok.\n\nEski mesajların hepsini bir kerede eklemek '
                            'için WhatsApp\'ta koçun sohbetini açın: ⋮ → Diğer → Sohbeti dışa '
                            'aktar → Medya olmadan → Eğitim Takip.'
                        : 'Henüz koç notu yok. Velin eklediğinde burada görünecek.',
                    textAlign: TextAlign.center,
                  ),
                ),
              const SizedBox(height: 8),
              Row(children: [
                IconButton(
                    tooltip: 'Önceki hafta',
                    icon: const Icon(Icons.chevron_left),
                    onPressed: () => _haftaSec(_kaydir(_hafta, -7))),
                Expanded(
                  child: Text(
                      '${fmtShort(_hafta)} – ${fmtShort(_kaydir(_hafta, 6))}'
                      '${_hafta == _buHafta ? ' (bu hafta)' : ''}',
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontWeight: FontWeight.w700)),
                ),
                IconButton(
                    tooltip: 'Sonraki hafta',
                    icon: const Icon(Icons.chevron_right),
                    onPressed: () => _haftaSec(_kaydir(_hafta, 7))),
              ]),
              if (hafta.isEmpty && !planVar && haftaOdevi.isEmpty && l.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  child: Column(children: [
                    const Text('Bu haftaya ait koç mesajı yok.'),
                    if (dolu != null)
                      TextButton(
                          onPressed: () => _haftaSec(dolu!.hafta),
                          child: Text('Son mesaja git (${fmtShort(dolu.tarih)})')),
                  ]),
                ),
              for (final n in hafta.where((n) => n.tur == 'plan')) ...[
                SectionTitle('Haftalık plan • ${fmtShort(n.tarih)}'),
                _maddeKarti(n, odevler),
              ],
              if (planVar) ...[
                const SectionTitle('Çalışma programı'),
                _programKarti(plan),
              ],
              if (kontroller.isNotEmpty) ...[
                const SectionTitle('Ödev kontrolü'),
                Card(
                  margin: EdgeInsets.zero,
                  child: Column(children: [
                    for (final (m, t) in kontroller) _kontrolSatiri(m, t),
                  ]),
                ),
              ],
              if (eklenmemis.isNotEmpty) ...[
                const SectionTitle('Grup ödevleri'),
                Card(
                  margin: EdgeInsets.zero,
                  child: Column(children: [
                    for (final (i, m) in eklenmemis.indexed) _maddeSatiri(i, m, odevler),
                    if (eklenmemis.length > 1)
                      TextButton.icon(
                          onPressed: () => _hepsiniOdevYap(eklenmemis),
                          icon: const Icon(Icons.playlist_add_check),
                          label: const Text('Hepsini ödevlere ekle')),
                  ]),
                ),
              ],
              if (haftaOdevi.isNotEmpty) ...[
                SectionTitle('Yapılacaklar (${haftaOdevi.where((h) => !h.done).length} kaldı)'),
                Card(
                  margin: EdgeInsets.zero,
                  child: Column(children: [
                    for (final h in haftaOdevi)
                      CheckboxListTile(
                        value: h.done,
                        controlAffinity: ListTileControlAffinity.leading,
                        title: Text(h.title,
                            style: TextStyle(
                                fontSize: 14,
                                decoration: h.done ? TextDecoration.lineThrough : null)),
                        subtitle: h.dueDate == null ? null : Text('Son gün: ${fmtShort(h.dueDate)}'),
                        onChanged: (v) => runSafe(context,
                            () => Db.setHomeworkDone(sid, h.id, widget.me, v ?? false)),
                      ),
                  ]),
                ),
              ],
              for (final n in hafta.where((n) => n.tur == 'analiz')) ...[
                SectionTitle('Analiz ve öneriler • ${fmtShort(n.tarih)}'),
                _maddeKarti(n, odevler),
                if (analizler.isNotEmpty && n.id == analizler.first.id) ..._karsilastirma(n),
              ],
              if (mesajlar.isNotEmpty || duyurular.isNotEmpty)
                const SectionTitle('Haftanın mesajları'),
              for (final n in mesajlar) _notKarti(n),
              if (duyurular.isNotEmpty)
                Card(
                  child: ExpansionTile(
                    leading: const Icon(Icons.campaign_outlined),
                    title: Text('Grup duyuruları (${duyurular.length})'),
                    childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                    expandedCrossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (final m in duyurular)
                        Padding(padding: const EdgeInsets.only(bottom: 8), child: Text('• $m')),
                    ],
                  ),
                ),
            ],
          );
        },
      );

  Widget _kontrolSatiri(String m, DateTime t) {
    final i = m.indexOf(': ');
    final sonuc = i < 0 ? m : m.substring(i + 2);
    final k = KitapKatalog.kelimelereAyir(sonuc).join(' ');
    final tamam = k.startsWith('yapti') || k.startsWith('tam');
    return ListTile(
      dense: true,
      leading: Icon(tamam ? Icons.check_circle : Icons.error_outline,
          color: tamam ? Colors.green : Colors.orange.shade800),
      title: Text(i < 0 ? 'Ödev' : m.substring(0, i)),
      subtitle: Text(fmtShort(t)),
      trailing: Text(sonuc, style: const TextStyle(fontWeight: FontWeight.w700)),
    );
  }

  Widget _maddeKarti(KocNotu n, List<Homework> odevler) => Column(children: [
        if (n.eksik) _eksikUyarisi(),
        Card(
          margin: EdgeInsets.zero,
          child: Column(children: [
            for (final (i, m) in n.maddeler.indexed) _maddeSatiri(i, m, odevler),
            if (n.tur != 'analiz' && n.maddeler.length > 1)
              TextButton.icon(
                  onPressed: () {
                    final yeni = [
                      for (final m in n.maddeler)
                        if (!odevler.any((h) => h.title == _baslik(m))) m,
                    ];
                    if (yeni.isEmpty) {
                      showInfo(context, 'Hepsi zaten ödevlerde.');
                    } else {
                      _hepsiniOdevYap(yeni);
                    }
                  },
                  icon: const Icon(Icons.playlist_add_check),
                  label: const Text('Hepsini ödevlere ekle')),
          ]),
        ),
      ]);

  /// Uygulamada o hafta için hazırlanmış programın özeti.
  Widget _programKarti(HaftalikPlan p) => Card(
        margin: EdgeInsets.zero,
        child: Column(children: [
          for (var g = 0; g < 7; g++)
            if (p.gunler[g].isNotEmpty)
              ListTile(
                dense: true,
                title: Text('${gunUzun[g]} • ${sureYaz(p.gunDakika(g))}',
                    style: const TextStyle(fontWeight: FontWeight.w700)),
                subtitle: Text([
                  for (final b in p.gunler[g])
                    '${b.tamam ? '✓ ' : ''}${b.ders}${b.konu.isEmpty ? '' : ': ${b.konu}'} (${b.dakika} dk)',
                ].join('\n')),
              ),
        ]),
      );

  Widget _whatsappKarti() => Card(
        margin: EdgeInsets.zero,
        child: ListTile(
          leading: Icon(_acik ? Icons.mark_chat_read_outlined : Icons.chat_outlined,
              color: _acik ? Colors.green.shade700 : null),
          title: Text(_acik ? 'WhatsApp okuma açık' : 'WhatsApp mesajlarını otomatik oku'),
          subtitle: Text(_acik
              ? 'Koçun mesajları bu telefona gelince eklenir.'
              : 'Koçun mesajları geldikçe kendiliğinden eklensin.'),
          trailing: _acik
              ? TextButton(onPressed: _kapat, child: const Text('Kapat'))
              : FilledButton.tonal(onPressed: _ac, child: const Text('Aç')),
        ),
      );

  Widget _eksikUyarisi() => Card(
        color: Colors.orange.shade50,
        child: ListTile(
          leading: Icon(Icons.warning_amber, color: Colors.orange.shade800),
          title: const Text('Mesajın sonu eksik olabilir',
              style: TextStyle(color: Colors.black87)),
          subtitle: const Text(
              'Bildirim uzun mesajları kesebiliyor. WhatsApp\'tan tam mesajı kopyalayıp '
              '"Kopyaladığım mesajı ekle"ye basın.',
              style: TextStyle(color: Colors.black87)),
        ),
      );

  /// Analizde adı geçen derslerin deneme netleri.
  List<Widget> _karsilastirma(KocNotu n) {
    final d = _denemeler.value ?? const <LgsDeneme>[];
    final dersler = metindekiDersler(n.maddeler.join(' '));
    if (d.isEmpty || dersler.isEmpty) return const [];
    double? ort(Iterable<LgsDeneme> l, LgsDers x) {
      final v = [for (final e in l) if (e.dersler[x.ad] != null) e.dersler[x.ad]!.net];
      return v.isEmpty ? null : v.reduce((a, b) => a + b) / v.length;
    }

    Widget satir(LgsDers x) {
      final yeni = ort(d.take(3), x);
      final eski = ort(d.skip(3).take(3), x);
      final son = d.first.dersler[x.ad];
      final fark = yeni != null && eski != null ? yeni - eski : null;
      return ListTile(
        leading: Icon(x.ikon, color: x.renk),
        title: Text(x.ad),
        subtitle: Text([
          if (yeni != null) 'Son 3 deneme: ${yeni.toStringAsFixed(1)} net (${x.soru} soruda)',
          if (eski != null) 'Önceki 3: ${eski.toStringAsFixed(1)} net',
          if (son != null) 'Son denemede ${son.y} yanlış, ${son.b} boş',
        ].join('\n')),
        trailing: fark == null
            ? null
            : Icon(
                fark > 0.5
                    ? Icons.trending_up
                    : (fark < -0.5 ? Icons.trending_down : Icons.trending_flat),
                color:
                    fark > 0.5 ? Colors.green : (fark < -0.5 ? Colors.red : Colors.grey)),
      );
    }

    return [
      const SectionTitle('Denemelerle karşılaştırma'),
      Card(
          margin: EdgeInsets.zero,
          child: Column(children: [for (final x in dersler) satir(x)])),
    ];
  }

  Widget _notKarti(KocNotu n) => Card(
        child: ExpansionTile(
          leading: Icon(switch (n.tur) {
            'devamsizlik' => Icons.event_busy,
            'odev' => Icons.assignment_late_outlined,
            'liste' => Icons.assignment_outlined,
            'plan' => Icons.calendar_month_outlined,
            'duyuru' => Icons.campaign_outlined,
            _ => Icons.insights,
          }),
          title: Text(n.turAdi),
          subtitle: Text('${fmtDate(n.tarih)}${n.eksik ? ' • eksik olabilir' : ''}'),
          childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
          expandedCrossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final m in n.maddeler)
              Padding(padding: const EdgeInsets.only(bottom: 6), child: Text('• $m')),
            if (widget.me.role.isAdult)
              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  icon: const Icon(Icons.delete_outline, size: 18),
                  label: const Text('Sil'),
                  onPressed: () async {
                    final ok = await confirm(context,
                        title: 'Notu sil',
                        message: '${fmtDate(n.tarih)} tarihli not silinsin mi?',
                        ok: 'Sil',
                        destructive: true);
                    if (ok && mounted) {
                      await runSafe(context, () => TakipDb.sil(sid, 'kocNotlari', n.id));
                    }
                  },
                ),
              ),
          ],
        ),
      );
}
