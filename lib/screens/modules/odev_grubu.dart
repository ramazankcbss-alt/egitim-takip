import 'package:flutter/material.dart';

import '../../lgs.dart' show haftaBasi;
import '../../models.dart';
import '../../services/db.dart';
import '../../services/koc_notlari.dart';
import '../../widgets/common.dart';
import '../../widgets/mesaj_yapistir.dart';

/// Ödevler bölümünün başındaki WhatsApp grubu: bağlantı ve öğrencinin
/// son ödev kontrol sonuçları.
class OdevGrubu extends StatefulWidget {
  const OdevGrubu({super.key, required this.student, required this.me});

  final Student student;
  final AppUser me;

  @override
  State<OdevGrubu> createState() => _OdevGrubuState();
}

class _OdevGrubuState extends State<OdevGrubu> with WidgetsBindingObserver {
  Student get o => widget.student;
  bool get _veli => o.isParent(widget.me.uid);
  late final LiveValue<List<KocNotu>> _notlar = LiveValue(KocDb.notlar(o.id));
  bool _acik = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _durumOku();
    if (_veli) KocAktarici.yenidenIsle(o, widget.me);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _notlar.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _durumOku();
  }

  Future<void> _durumOku() async {
    if (!KocAktarici.okumaVar) return;
    final izin = await KocAktarici.izinVar();
    final (_, grup, sid) = await KocAktarici.ayar();
    if (mounted) setState(() => _acik = izin && grup.isNotEmpty && sid == o.id);
  }

  Future<void> _duzenle() async {
    final c = TextEditingController(text: o.kocGrup);
    final secim = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Ödev grubu'),
        content: TextField(
          controller: c,
          autofocus: true,
          maxLength: 60,
          decoration: const InputDecoration(
            labelText: 'WhatsApp grubunun adı',
            helperText: 'WhatsApp\'taki adını aynen yazın.',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          if (o.kocGrup.isNotEmpty)
            TextButton(
                onPressed: () => Navigator.pop(ctx, ''), child: const Text('Bağlantıyı kaldır')),
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Vazgeç')),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, c.text.trim()), child: const Text('Kaydet')),
        ],
      ),
    );
    WidgetsBinding.instance.addPostFrameCallback((_) => c.dispose());
    if (secim == null || !mounted) return;
    final ok = await runSafe(context, () => Db.updateStudentAyarlar(o.id, {'kocGrup': secim}));
    if (!ok || !KocAktarici.okumaVar) return;
    await _bagla(secim);
  }

  Future<void> _bagla(String grup) async {
    final (koc, _, _) = await KocAktarici.ayar();
    await KocAktarici.ayarla(koc, grup, o.id);
    if (grup.isNotEmpty && mounted) await whatsappIzniIste(context, '"$grup" grubunun');
    await _durumOku();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: _notlar,
        builder: (context, _) {
          final kontrol = (_notlar.value ?? const <KocNotu>[])
              .where((n) => n.tur == 'kontrol')
              .toList(); // yeniden eskiye
          final sonHafta = kontrol.isEmpty ? null : haftaBasi(kontrol.first.tarih);
          final satirlar = <String>{
            for (final n in kontrol)
              if (haftaBasi(n.tarih) == sonHafta) ...n.maddeler,
          };
          return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            if (_veli)
              Card(
                margin: const EdgeInsets.only(bottom: 8),
                child: Column(children: [
                  ListTile(
                    leading: Icon(Icons.groups_outlined,
                        color: _acik ? Colors.green.shade700 : null),
                    title: Text(o.kocGrup.isEmpty ? 'Ödev grubunu bağla' : o.kocGrup),
                    subtitle: Text(o.kocGrup.isEmpty
                        ? 'WhatsApp grubundaki ders ödevleri buraya eklensin.'
                        : (_acik
                            ? 'Yeni ödevler kendiliğinden eklenir.'
                            : 'Otomatik alma kapalı.')),
                    trailing: o.kocGrup.isNotEmpty && !_acik && KocAktarici.okumaVar
                        ? FilledButton.tonal(
                            onPressed: () => _bagla(o.kocGrup), child: const Text('Aç'))
                        : IconButton(
                            tooltip: 'Grubu düzenle',
                            icon: Icon(o.kocGrup.isEmpty ? Icons.add_link : Icons.edit),
                            onPressed: _duzenle),
                    onTap: _duzenle,
                  ),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton.icon(
                      onPressed: () => mesajYapistir(context, o, widget.me, grup: true),
                      icon: const Icon(Icons.content_paste, size: 18),
                      label: const Text('Kopyaladığım grup mesajını ekle'),
                    ),
                  ),
                ]),
              ),
            if (satirlar.isNotEmpty)
              Card(
                margin: const EdgeInsets.only(bottom: 8),
                child: ExpansionTile(
                  initiallyExpanded: true,
                  leading: const Icon(Icons.fact_check_outlined),
                  title: const Text('Son ödev kontrolü'),
                  subtitle: Text(fmtDate(kontrol.first.tarih)),
                  children: [
                    for (final m in satirlar) _KontrolSatiri(m),
                    TextButton.icon(
                      icon: const Icon(Icons.history, size: 18),
                      label: const Text('Geçmiş kontroller'),
                      onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(
                          builder: (_) => KontrolGecmisi(student: o, kontroller: kontrol))),
                    ),
                  ],
                ),
              ),
          ]);
        },
      );
}

class _KontrolSatiri extends StatelessWidget {
  const _KontrolSatiri(this.madde);

  final String madde;

  @override
  Widget build(BuildContext context) {
    final (ders, sonuc) = kontrolAyir(madde);
    final tamam = kontrolTamamMi(sonuc);
    return ListTile(
      dense: true,
      leading: Icon(tamam ? Icons.check_circle : Icons.error_outline,
          color: tamam ? Colors.green : Colors.orange.shade800),
      title: Text(ders),
      trailing: Text(sonuc, style: const TextStyle(fontWeight: FontWeight.w700)),
    );
  }
}

/// Öğrencinin bütün ödev kontrol sonuçları: ders özeti ve hafta hafta liste.
class KontrolGecmisi extends StatelessWidget {
  const KontrolGecmisi({super.key, required this.student, required this.kontroller});

  final Student student;
  final List<KocNotu> kontroller; // yeniden eskiye

  @override
  Widget build(BuildContext context) {
    final haftalar = <DateTime, Set<String>>{};
    for (final n in kontroller) {
      (haftalar[haftaBasi(n.tarih)] ??= {}).addAll(n.maddeler);
    }
    final ozet = kontrolOzeti(haftalar.values.expand((m) => m));
    return Scaffold(
      appBar: AppBar(title: const Text('Ödev kontrolleri')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 32),
        children: [
          const SectionTitle('Derslere göre'),
          Card(
            margin: EdgeInsets.zero,
            child: Column(children: [
              for (final (ders, y, t) in ozet)
                ListTile(
                  title: Text(ders),
                  subtitle: Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: LinearProgressIndicator(
                        value: y / t,
                        minHeight: 6,
                        color: y == t ? Colors.green : Colors.orange.shade800),
                  ),
                  trailing: Text(y == t ? '$t/$t yaptı' : '${t - y} eksik ($y/$t)',
                      style: const TextStyle(fontWeight: FontWeight.w700)),
                ),
            ]),
          ),
          for (final h in haftalar.entries) ...[
            SectionTitle('${fmtShort(h.key)} – '
                '${fmtShort(DateTime(h.key.year, h.key.month, h.key.day + 6))}'),
            Card(
              margin: EdgeInsets.zero,
              child: Column(children: [for (final m in h.value) _KontrolSatiri(m)]),
            ),
          ],
        ],
      ),
    );
  }
}
