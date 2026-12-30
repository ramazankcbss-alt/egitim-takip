import 'package:flutter/material.dart';

import '../../lgs.dart' show gunKisa, sureYaz;
import '../../models.dart';
import '../../services/program_db.dart';
import '../../services/takip_db.dart';
import '../../widgets/common.dart';

/// Tekrarlanan bir meşguliyetin formdaki hâli (iş, tarla, aile).
class _Kalem {
  _Kalem(this.tur, this.ad, this.acik, this.gunler, this.bas, this.bit, this.id);
  final String tur;
  final String ad;
  bool acik;
  Set<int> gunler;
  int bas, bit;
  final String? id;
}

/// Okula gitmeyen, çalışan kişinin haftalık programı: iş, tarla ve aile
/// saatleri, uyku düzeni, çalışma zamanı tercihi ve günlük hedef tek formda.
class CalisanProgramSheet extends StatefulWidget {
  const CalisanProgramSheet({
    super.key,
    required this.sid,
    required this.me,
    required this.etkinlikler,
    required this.duzen,
  });

  final String sid;
  final AppUser me;
  final List<ProgramEtkinligi> etkinlikler;
  final GunDuzeni duzen;

  @override
  State<CalisanProgramSheet> createState() => _CalisanProgramSheetState();
}

class _CalisanProgramSheetState extends State<CalisanProgramSheet> {
  late final List<_Kalem> _kalemler = [
    _kalem('is', 'İş', widget.etkinlikler.isEmpty, {0, 1, 2, 3, 4}, 8 * 60, 18 * 60),
    _kalem('tarla', 'Tarla / bahçe', false, {5}, 8 * 60, 13 * 60),
    _kalem('aile', 'Aile zamanı', false, {6}, 14 * 60, 19 * 60),
  ];
  late final Map<String, int> _d = {
    for (final e in widget.duzen.toMap().entries)
      if (e.value is int) e.key: e.value as int,
  };
  late String _zaman =
      widget.duzen.calismaZamani.isEmpty ? 'aksam' : widget.duzen.calismaZamani;
  bool _mesgul = false;

  /// Aynı türde kayıtlı etkinlik varsa onu düzenler, yoksa öneriyle başlar.
  _Kalem _kalem(String tur, String ad, bool acik, Set<int> gunler, int bas, int bit) {
    for (final e in widget.etkinlikler) {
      if (e.tur == tur) return _Kalem(tur, e.ad, true, {...e.gunler}, e.bas, e.bit, e.id);
    }
    return _Kalem(tur, ad, acik, gunler, bas, bit, null);
  }

  Future<int?> _saat(int v) async {
    final t = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: (v ~/ 60) % 24, minute: v % 60),
      builder: (ctx, child) => MediaQuery(
          data: MediaQuery.of(ctx).copyWith(alwaysUse24HourFormat: true), child: child!),
    );
    return t == null ? null : t.hour * 60 + t.minute;
  }

  GunDuzeni get _duzen => widget.duzen.kopya({..._d, 'calismaZamani': _zaman});

  /// Formdaki hâliyle bütün etkinlikler (önizleme ve plan süreleri için).
  List<ProgramEtkinligi> get _etkinlikler {
    final formda = {for (final k in _kalemler) if (k.id != null) k.id};
    return [
      ...widget.etkinlikler.where((e) => !formda.contains(e.id)),
      for (final k in _kalemler)
        if (k.acik && k.gunler.isNotEmpty)
          ProgramEtkinligi(
              id: k.id ?? k.tur,
              ad: k.ad,
              tur: k.tur,
              gunler: k.gunler.toList()..sort(),
              bas: k.bas,
              bit: k.bit,
              createdBy: widget.me.uid),
    ];
  }

  Future<void> _kaydet() async {
    for (final k in _kalemler.where((k) => k.acik)) {
      if (k.gunler.isEmpty) {
        showInfo(context, '${k.ad}: en az bir gün seç ya da kapat.');
        return;
      }
      if (k.bit <= k.bas) {
        showInfo(context, '${k.ad}: bitiş saati başlangıçtan sonra olmalı.');
        return;
      }
    }
    final sureler = [
      for (final g in ZamanMotoru(_etkinlikler, _duzen).hafta()) g.calismaDk,
    ];
    setState(() => _mesgul = true);
    final nav = Navigator.of(context);
    final ok = await runSafe(context, () async {
      for (final k in _kalemler) {
        if (k.acik) {
          await ProgramDb.etkinlikKaydet(widget.sid, widget.me,
              id: k.id,
              ad: k.ad,
              tur: k.tur,
              gunler: k.gunler.toList()..sort(),
              bas: k.bas,
              bit: k.bit);
        } else if (k.id != null) {
          await ProgramDb.etkinlikSil(widget.sid, k.id!);
        }
      }
      await ProgramDb.duzenKaydet(widget.sid, widget.me, _duzen);
      await TakipDb.musaitlikKaydet(widget.sid, widget.me, sureler);
    },
        success: 'Programın hazır. Plan sekmesinde "Adaptif plan hazırla" dersleri bu '
            'sürelere dağıtır.');
    if (ok) {
      nav.pop();
    } else if (mounted) {
      setState(() => _mesgul = false);
    }
  }

  Widget _saatDugmesi(int v, ValueChanged<int> degisti) => OutlinedButton(
        onPressed: () async {
          final y = await _saat(v);
          if (y != null) setState(() => degisti(y));
        },
        child: Text(saatYaz(v)),
      );

  Widget _kalemKarti(_Kalem k) {
    final t = etkinlikTuru(k.tur);
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: Column(
        children: [
          SwitchListTile(
            secondary: Icon(t.ikon, color: t.renk),
            title: Text(k.ad, style: const TextStyle(fontWeight: FontWeight.w700)),
            value: k.acik,
            onChanged: (v) => setState(() => k.acik = v),
          ),
          if (k.acik)
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
              child: Column(children: [
                Wrap(
                  spacing: 4,
                  children: [
                    for (var g = 0; g < 7; g++)
                      FilterChip(
                        visualDensity: VisualDensity.compact,
                        label: Text(gunKisa[g]),
                        selected: k.gunler.contains(g),
                        onSelected: (v) =>
                            setState(() => v ? k.gunler.add(g) : k.gunler.remove(g)),
                      ),
                  ],
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _saatDugmesi(k.bas, (v) => k.bas = v),
                    const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 8), child: Text('–')),
                    _saatDugmesi(k.bit, (v) => k.bit = v),
                  ],
                ),
              ]),
            ),
        ],
      ),
    );
  }

  /// Yatış gece yarısını geçebilir (00:30 -> 24:30).
  Widget _ikiSaat(String ad, String kalkis, String yatma) => ListTile(
        contentPadding: EdgeInsets.zero,
        title: Text(ad),
        trailing: Row(mainAxisSize: MainAxisSize.min, children: [
          _saatDugmesi(_d[kalkis]!, (v) => _d[kalkis] = v),
          const SizedBox(width: 6),
          _saatDugmesi(_d[yatma]!, (v) => _d[yatma] = v < 4 * 60 ? v + 1440 : v),
        ]),
      );

  Widget _sure(String k, String ad, int adim, int enCok) => ListTile(
        contentPadding: EdgeInsets.zero,
        title: Text(ad),
        trailing: Row(mainAxisSize: MainAxisSize.min, children: [
          IconButton(
              onPressed: _d[k]! - adim < 0 ? null : () => setState(() => _d[k] = _d[k]! - adim),
              icon: const Icon(Icons.remove_circle_outline)),
          SizedBox(
              width: 60,
              child: Text(sureYaz(_d[k]!),
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontWeight: FontWeight.w700))),
          IconButton(
              onPressed:
                  _d[k]! + adim > enCok ? null : () => setState(() => _d[k] = _d[k]! + adim),
              icon: const Icon(Icons.add_circle_outline)),
        ]),
      );

  @override
  Widget build(BuildContext context) {
    const baslik = TextStyle(fontWeight: FontWeight.w700);
    final hafta = ZamanMotoru(_etkinlikler, _duzen).hafta();
    final toplam = hafta.fold(0, (s, g) => s + g.calismaDk);
    return SheetFrame(
      title: 'Programımı kur',
      children: [
        for (final k in _kalemler) _kalemKarti(k),
        const SizedBox(height: 8),
        const Text('Ne zaman ders çalışırsın?', style: baslik),
        const SizedBox(height: 6),
        Wrap(
          spacing: 6,
          children: [
            for (final (id, ad) in const [
              ('aksam', 'İşten sonra'),
              ('sabah', 'İşten önce'),
              ('ikisi', 'İkisi de'),
            ])
              ChoiceChip(
                label: Text(ad),
                selected: _zaman == id,
                onSelected: (_) => setState(() => _zaman = id),
              ),
          ],
        ),
        const SizedBox(height: 12),
        const Text('Kalkış ve yatış', style: baslik),
        _ikiSaat('Hafta içi', 'haftaIciKalkis', 'haftaIciYatma'),
        _ikiSaat('Hafta sonu', 'haftaSonuKalkis', 'haftaSonuYatma'),
        ListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Akşam yemeği'),
          trailing: _saatDugmesi(_d['yemekBas']!, (v) => _d['yemekBas'] = v),
        ),
        _sure('yolDk', 'Yol (tek yön)', 5, 90),
        _sure('dinlenmeDk', 'İşten dönünce dinlenme', 15, 120),
        const Text('Günlük çalışma hedefi', style: baslik),
        _sure('hedefHaftaIci', 'Hafta içi', 15, 480),
        _sure('hedefHaftaSonu', 'Hafta sonu', 30, 600),
        Card(
          color: Theme.of(context).colorScheme.primaryContainer,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Haftada ${sureYaz(toplam)} çalışma', style: baslik),
                const SizedBox(height: 4),
                for (final g in hafta)
                  Text('${gunKisa[g.gun]}: ${g.calisma.isEmpty ? '—' : '${saatYaz(g.calisma.first.bas)}–${saatYaz(g.calisma.last.bit)} (${sureYaz(g.calismaDk)})'}',
                      style: const TextStyle(fontSize: 12.5)),
                if (_zaman == 'sabah' &&
                    hafta.any((g) => g.dolu.any((a) => a.tur == 'is') &&
                        g.calisma.every((c) => c.bas > 12 * 60)))
                  const Padding(
                    padding: EdgeInsets.only(top: 6),
                    child: Text('Sabah yer kalmıyor. Kalkışı erkene alırsan işten önceye ders yerleşir.',
                        style: TextStyle(fontSize: 12)),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        FilledButton(
          style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
          onPressed: _mesgul ? null : _kaydet,
          child: const Text('Programı kaydet'),
        ),
      ],
    );
  }
}
