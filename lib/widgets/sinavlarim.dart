import 'package:flutter/material.dart';

import '../models.dart';
import '../ozel_sinav.dart';
import '../services/db.dart';
import 'common.dart';

/// Kullanıcının kendi eklediği sınavlar: geri sayım, ekleme, düzenleme.
class SinavlarimKarti extends StatelessWidget {
  const SinavlarimKarti({super.key, required this.student, required this.me});

  final Student student;
  final AppUser me;

  bool get _yetki => student.isParent(me.uid);

  Future<void> _duzenle(BuildContext context, OzelSinav? s, {int? indeks}) =>
      openSheet<void>(context, _SinavSheet(student: student, sinav: s, indeks: indeks));

  Future<void> _ekle(BuildContext context) async {
    final secim = await showDialog<int>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: const Text('Hangi sınavı ekleyelim?'),
        children: [
          for (final (i, s) in ozelSinavSablonlari.indexed)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(ctx, i),
              child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8), child: Text(s.ad)),
            ),
          SimpleDialogOption(
            onPressed: () => Navigator.pop(ctx, -1),
            child: const Padding(
              padding: EdgeInsets.symmetric(vertical: 8),
              child: Text('Başka bir sınav (kendim yazacağım)',
                  style: TextStyle(fontWeight: FontWeight.w700)),
            ),
          ),
        ],
      ),
    );
    if (secim == null || !context.mounted) return;
    await _duzenle(context, secim < 0 ? null : ozelSinavSablonlari[secim]);
  }

  @override
  Widget build(BuildContext context) {
    final liste = student.ozelSinavlar.indexed.toList()
      ..sort((a, b) {
        final ta = a.$2.tarih, tb = b.$2.tarih;
        if (ta == null || tb == null) return ta == tb ? 0 : (ta == null ? 1 : -1);
        return ta.compareTo(tb);
      });
    if (liste.isEmpty && !_yetki) return const SizedBox.shrink();
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(4, 8, 4, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(12, 4, 12, 4),
              child: Text('Kendi sınavlarım',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
            ),
            if (liste.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 12),
                child: Text('Listede olmayan bir sınava da hazırlanıyorsan tarihini ve '
                    'derslerini ekle; haftalık plana girsin.'),
              ),
            for (final (i, s) in liste)
              ListTile(
                leading: const Icon(Icons.event_note_outlined),
                title: Text(s.ad),
                subtitle: Text('${s.tarih == null ? 'Tarih girilmedi' : fmtDate(s.tarih)}'
                    ' • ${s.planda ? 'planda' : 'planda değil'}'),
                trailing: switch (s.kalanGun(DateTime.now())) {
                  null => null,
                  final int k when k < 0 => const Text('Geçti'),
                  0 => const Text('Bugün', style: TextStyle(fontWeight: FontWeight.w800)),
                  final int k =>
                    Text('$k gün', style: const TextStyle(fontWeight: FontWeight.w800)),
                },
                onTap: _yetki ? () => _duzenle(context, s, indeks: i) : null,
              ),
            if (_yetki)
              TextButton.icon(
                onPressed: () => _ekle(context),
                icon: const Icon(Icons.add),
                label: const Text('Sınav ekle'),
              ),
          ],
        ),
      ),
    );
  }
}

class _DersAlani {
  _DersAlani([OzelDers? d])
      : ad = TextEditingController(text: d?.ad ?? ''),
        konular = TextEditingController(text: d?.konular.join('\n') ?? '');
  final TextEditingController ad, konular;
  void dispose() {
    ad.dispose();
    konular.dispose();
  }
}

class _SinavSheet extends StatefulWidget {
  const _SinavSheet({required this.student, this.sinav, this.indeks});

  final Student student;
  final OzelSinav? sinav;

  /// Düzenlenen sınavın sırası; yeni sınavda null.
  final int? indeks;

  @override
  State<_SinavSheet> createState() => _SinavSheetState();
}

class _SinavSheetState extends State<_SinavSheet> {
  late final _ad = TextEditingController(text: widget.sinav?.ad ?? '');
  late DateTime? _tarih = widget.sinav?.tarih;
  late bool _planda = widget.sinav?.planda ?? true;
  late final List<_DersAlani> _dersler = [
    for (final d in widget.sinav?.dersler ?? const <OzelDers>[]) _DersAlani(d),
    if (widget.sinav == null) _DersAlani(),
  ];
  final List<_DersAlani> _silinen = [];
  bool _mesgul = false;

  @override
  void dispose() {
    _ad.dispose();
    for (final d in [..._dersler, ..._silinen]) {
      d.dispose();
    }
    super.dispose();
  }

  Future<void> _tarihSec() async {
    final b = today();
    final t = await showDatePicker(
      context: context,
      initialDate: _tarih != null && !_tarih!.isBefore(b) ? _tarih! : b,
      firstDate: b,
      lastDate: DateTime(b.year + 5, 12, 31),
    );
    if (t != null) {
      setState(() {
        _tarih = t;
        _planda = true;
      });
    }
  }

  Future<void> _yaz(List<OzelSinav> liste, String mesaj) async {
    setState(() => _mesgul = true);
    final nav = Navigator.of(context);
    final ok = await runSafe(
      context,
      () => Db.updateStudentAyarlar(
          widget.student.id, {'ozelSinavlar': [for (final s in liste) s.toMap()]}),
      success: mesaj,
    );
    if (ok) {
      nav.pop();
    } else if (mounted) {
      setState(() => _mesgul = false);
    }
  }

  Future<void> _kaydet() async {
    final ad = _ad.text.trim();
    final dersler = <String, OzelDers>{};
    for (final d in _dersler) {
      final a = d.ad.text.trim();
      if (a.isEmpty) continue;
      dersler[a] = OzelDers(a, {
        ...?dersler[a]?.konular,
        for (final k in d.konular.text.split('\n'))
          if (k.trim().isNotEmpty) k.trim(),
      }.toList());
    }
    if (ad.isEmpty || dersler.isEmpty) {
      showInfo(context, ad.isEmpty ? 'Sınavın adını yaz.' : 'En az bir ders yaz.');
      return;
    }
    final yeni = OzelSinav(
      ad: ad,
      tarih: _tarih,
      planda: _planda,
      aciklama: widget.sinav?.aciklama ?? '',
      dersler: dersler.values.toList(),
    );
    final liste = [...widget.student.ozelSinavlar];
    if (widget.indeks != null && widget.indeks! < liste.length) {
      liste[widget.indeks!] = yeni;
    } else {
      liste.add(yeni);
    }
    await _yaz(liste,
        _planda ? 'Kaydedildi. Plan sekmesinde planı yeniden hazırla.' : 'Sınav kaydedildi.');
  }

  Future<void> _sil() async {
    final ok = await confirm(context,
        title: 'Sınav silinsin mi?',
        message: 'Sınav ve dersleri listeden çıkar. Girdiğin soru kayıtları silinmez.',
        ok: 'Sil');
    if (!ok || !mounted) return;
    await _yaz([...widget.student.ozelSinavlar]..removeAt(widget.indeks!), 'Sınav silindi.');
  }

  @override
  Widget build(BuildContext context) {
    return SheetFrame(
      title: widget.indeks == null ? 'Sınav ekle' : 'Sınavı düzenle',
      children: [
        TextField(
          controller: _ad,
          maxLength: 100,
          maxLines: null,
          decoration: const InputDecoration(
              labelText: 'Sınavın adı', border: OutlineInputBorder(), counterText: ''),
        ),
        if (widget.sinav?.aciklama.isNotEmpty == true) ...[
          const SizedBox(height: 8),
          Text(widget.sinav!.aciklama, style: const TextStyle(fontSize: 13)),
        ],
        const SizedBox(height: 8),
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.event),
          title: Text(_tarih == null ? 'Sınav tarihini seç' : fmtDate(_tarih)),
          subtitle: _tarih == null ? const Text('Açıklanmadıysa boş bırak') : null,
          trailing: _tarih == null
              ? null
              : IconButton(
                  tooltip: 'Tarihi kaldır',
                  icon: const Icon(Icons.clear),
                  onPressed: () => setState(() => _tarih = null)),
          onTap: _tarihSec,
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Haftalık plana al'),
          subtitle: const Text('Sınav yaklaştıkça derslerine daha çok yer verilir'),
          value: _planda,
          onChanged: (v) => setState(() => _planda = v),
        ),
        const Text('Dersler', style: TextStyle(fontWeight: FontWeight.w700)),
        for (final d in _dersler) ...[
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: d.ad,
                  maxLength: 60,
                  decoration: const InputDecoration(
                      labelText: 'Ders', border: OutlineInputBorder(), counterText: ''),
                ),
              ),
              IconButton(
                tooltip: 'Dersi çıkar',
                icon: const Icon(Icons.delete_outline),
                onPressed: () => setState(() {
                  _dersler.remove(d);
                  _silinen.add(d);
                }),
              ),
            ],
          ),
          const SizedBox(height: 6),
          TextField(
            controller: d.konular,
            minLines: 2,
            maxLines: 8,
            decoration: const InputDecoration(
                labelText: 'Konular (her satıra bir konu)', border: OutlineInputBorder()),
          ),
        ],
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: () => setState(() => _dersler.add(_DersAlani())),
            icon: const Icon(Icons.add),
            label: const Text('Ders ekle'),
          ),
        ),
        const SizedBox(height: 8),
        FilledButton(
          style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
          onPressed: _mesgul ? null : _kaydet,
          child: const Text('Kaydet'),
        ),
        if (widget.indeks != null)
          TextButton(
            onPressed: _mesgul ? null : _sil,
            child: Text('Sınavı sil', style: TextStyle(color: Theme.of(context).colorScheme.error)),
          ),
      ],
    );
  }
}
