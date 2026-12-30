import 'package:flutter/material.dart';

import '../calisma_donemi.dart';
import '../lgs.dart' show haftaAnahtari, haftaBasi;
import '../models.dart';
import '../osym.dart';
import '../services/db.dart';
import '../services/plan_motoru.dart';
import '../services/takip_db.dart';
import '../services/takip_dersleri.dart';
import '../widgets/common.dart';

/// Hedef sınavlar.
const hedefSinavlar = <(String, String, IconData)>[
  ('okul', 'Okul dersleri', Icons.school_outlined),
  ('LGS', 'LGS', Icons.flag_outlined),
  ('YKS', 'YKS (Üniversite)', Icons.account_balance_outlined),
  ('AGS', 'AGS / ÖABT (Öğretmenlik)', Icons.co_present_outlined),
];

const yksAlanlari = ['SAY', 'EA', 'SÖZ', 'DİL'];
const kpssDuzeyleri = ['Lisans', 'Önlisans', 'Ortaöğretim'];

/// Seçilen hedefe ve sınıfa göre öğrenci ekranında çıkacak, gizlenebilen
/// sekmeler: kimlik, ad. student_screen.dart'taki sekme koşullarıyla aynıdır.
List<(String, String)> secilebilirSekmeler(String hedef, String sinif) {
  final lgs = hedef == 'LGS';
  return [
    if (hedef == 'AGS') ('ags', 'AGS Hazırlık'),
    if (birlesikMi(hedef)) ('hazirlik', 'Ders Çalış'),
    ('oneriler', 'Önerilerim'),
    if (lgs) ('hiz', 'Hız Çalışması'),
    ('odevler', lgs ? 'Dersane Ödev' : 'Ödevler'),
    ('plan', lgs ? 'Koç / Plan' : 'Plan'),
    ('program', 'Program'),
    ('soru', 'Soru Takibi'),
    if (!okulDisi(sinif)) ('okul', 'Okul'),
    // ALES, KPSS ve Adalet uygulamadan çalışılır; kitap sekmeleri ayrı anahtarla açılır.
    if (!birlesikMi(hedef)) ...[
      ('kitaplar', 'Kitaplar'),
      ('testkitaplari', 'Test Kitapları'),
    ],
    ('testler', 'Testler'),
  ];
}

/// Sınıfa göre önerilen hedef.
String hedefOnerisi(String sinif) {
  if (sinif == '8. Sınıf') return 'LGS';
  if (ortaokulVeAlti(sinif)) return 'okul';
  if (sinif == '11. Sınıf' || sinif == '12. Sınıf' || sinif == 'Mezun') return 'YKS';
  if (sinif.startsWith('Üniversite')) return 'KPSS';
  return 'okul';
}

/// Sınıf, hedef sınav ve alana göre önerilen dersler.
List<String> dersOnerisi(String sinif, String hedef, String alan) {
  switch (hedef) {
    case 'LGS':
      return ['Türkçe', 'Matematik', 'Fen Bilimleri', 'T.C. İnkılap Tarihi', 'İngilizce', 'Din Kültürü'];
    case 'YKS':
      final tyt = ['Türkçe', 'Matematik', 'Geometri'];
      return switch (alan) {
        'EA' => [...tyt, 'Edebiyat', 'Tarih', 'Coğrafya', 'Felsefe', 'Din Kültürü', 'Fizik', 'Kimya', 'Biyoloji'],
        'SÖZ' => [...tyt, 'Edebiyat', 'Tarih', 'Coğrafya', 'Felsefe', 'Din Kültürü', 'Fizik', 'Kimya', 'Biyoloji'],
        'DİL' => [...tyt, 'İngilizce', 'Tarih', 'Coğrafya', 'Felsefe', 'Din Kültürü', 'Fizik', 'Kimya', 'Biyoloji'],
        _ => [...tyt, 'Fizik', 'Kimya', 'Biyoloji', 'Tarih', 'Coğrafya', 'Felsefe', 'Din Kültürü'],
      };
    case 'AGS':
      return ['Sözel Yetenek', 'Sayısal Yetenek', 'Tarih', 'Türkiye Coğrafyası', 'Eğitim Bilimleri',
        'Mevzuat', 'Alan Bilgisi (ÖABT)'];
  }
  if (birlesikMi(hedef)) {
    final p = hedefParcalari(hedef);
    return [
      if (p.contains('ALES') || p.contains('KPSS')) ...['Türkçe', 'Matematik', 'Geometri'],
      if (p.contains('KPSS')) ...['Tarih', 'Coğrafya', 'Vatandaşlık', 'Güncel Bilgiler'],
      if (p.contains('ADL')) ...aofAdaletDersleri,
    ];
  }
  // Okul dersleri
  final i = grades.indexOf(sinif);
  if (i <= grades.indexOf('4. Sınıf')) {
    return ['Türkçe', 'Matematik', 'Hayat Bilgisi', 'Fen Bilimleri', 'Sosyal Bilgiler', 'İngilizce'];
  }
  if (ortaokulVeAlti(sinif)) {
    return ['Türkçe', 'Matematik', 'Fen Bilimleri', 'Sosyal Bilgiler', 'İngilizce', 'Din Kültürü'];
  }
  return ['Edebiyat', 'Matematik', 'Fizik', 'Kimya', 'Biyoloji', 'Tarih', 'Coğrafya', 'Felsefe',
    'Din Kültürü', 'İngilizce'];
}

bool _kpssVar(String hedef) => sinavGruplari(hedef).contains('KPSS');

/// Formun ürettiği ayarlar.
class OgrenciAyarlari {
  OgrenciAyarlari({
    required this.sinif,
    required this.hedef,
    this.alan = '',
    this.dogumYili,
    required this.dersler,
    this.gizli = const [],
    this.kpssGrup = '',
    this.kitapKullan = false,
  });

  bool kitapKullan;

  /// '', 'A', 'B' ya da 'AB'
  String kpssGrup;
  String sinif;
  String hedef;
  String alan;
  int? dogumYili;
  List<String> dersler;
  List<String> gizli;

  factory OgrenciAyarlari.ogrenciden(Student s) {
    final hedef = s.hedefSinav.isNotEmpty ? s.hedefSinav : hedefOnerisi(s.grade);
    return OgrenciAyarlari(
      sinif: s.grade,
      hedef: hedef,
      alan: s.alan,
      dogumYili: s.dogumYili,
      dersler: s.dersler.isNotEmpty ? [...s.dersler] : dersOnerisi(s.grade, hedef, s.alan),
      gizli: [...s.gizliSekmeler],
      kpssGrup: s.kpssGrup,
      kitapKullan: s.kitapKullan,
    );
  }

  factory OgrenciAyarlari.yeni([String sinif = '12. Sınıf']) {
    final h = hedefOnerisi(sinif);
    final a = h == 'YKS' ? 'SAY' : (_kpssVar(h) ? 'Lisans' : '');
    return OgrenciAyarlari(sinif: sinif, hedef: h, alan: a, dersler: dersOnerisi(sinif, h, a));
  }

  Map<String, Object?> toMap() => {
        'hedefSinav': hedef,
        'alan': alan,
        'dogumYili': dogumYili,
        'dersler': dersler,
        'gizliSekmeler': gizli,
        'kpssGrup': _kpssVar(hedef) ? kpssGrubu(alan, kpssGrup) : '',
        'kitapKullan': kitapKullan,
      };
}

/// Sınıf / durum, hedef sınav, alan, doğum yılı, dersler ve sekmeler.
class OgrenciAyarFormu extends StatefulWidget {
  const OgrenciAyarFormu({super.key, required this.ayarlar, this.sekmeler = true});

  final OgrenciAyarlari ayarlar;
  final bool sekmeler;

  @override
  State<OgrenciAyarFormu> createState() => _OgrenciAyarFormuState();
}

class _OgrenciAyarFormuState extends State<OgrenciAyarFormu> {
  OgrenciAyarlari get a => widget.ayarlar;

  void _dersleriYenile() => a.dersler = dersOnerisi(a.sinif, a.hedef, a.alan);

  bool get _aGrubu =>
      _kpssVar(a.hedef) && kpssGrubu(a.alan, a.kpssGrup).contains('A');

  /// ALES, KPSS ve Adalet birlikte seçilebilir; elle eklenen dersler korunur.
  void _birlesikSec(String kod, bool ekle) {
    final p = birlesikMi(a.hedef) ? {...hedefParcalari(a.hedef)} : <String>{};
    ekle ? p.add(kod) : p.remove(kod);
    if (p.isEmpty) return; // en az bir hedef kalsın
    final eski = dersOnerisi(a.sinif, a.hedef, a.alan);
    setState(() {
      a.hedef = hedefKodu(p);
      if (!_kpssVar(a.hedef)) {
        a.alan = '';
        a.kpssGrup = '';
      } else if (!kpssDuzeyleri.contains(a.alan)) {
        a.alan = 'Lisans';
      }
      _aDersleriniAyikla();
      final yeni = dersOnerisi(a.sinif, a.hedef, a.alan);
      a.dersler = [
        ...yeni,
        ...a.dersler.where((d) => !eski.contains(d) && !yeni.contains(d)),
      ];
    });
  }

  void _grupSec(String g, bool ekle) => setState(() {
        final l = {...a.kpssGrup.split('').where((x) => x.isNotEmpty)};
        ekle ? l.add(g) : l.remove(g);
        a.kpssGrup = (l.toList()..sort()).join();
        _aDersleriniAyikla();
      });

  void _aDersleriniAyikla() {
    if (!_aGrubu) a.dersler = a.dersler.where((d) => !kpssADersleri.contains(d)).toList();
  }

  Future<void> _dersEkle() async {
    final c = TextEditingController();
    final ad = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Ders ekle'),
        content: TextField(
          controller: c,
          autofocus: true,
          textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(hintText: 'Ör. Geometri, Almanca'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Vazgeç')),
          FilledButton(onPressed: () => Navigator.pop(ctx, c.text.trim()), child: const Text('Ekle')),
        ],
      ),
    );
    WidgetsBinding.instance.addPostFrameCallback((_) => c.dispose());
    if (ad != null && ad.isNotEmpty && !a.dersler.contains(ad)) {
      setState(() => a.dersler = [...a.dersler, ad]);
    }
  }

  @override
  Widget build(BuildContext context) {
    final yil = DateTime.now().year;
    final tumDersler = {
      ...a.dersler,
      ...dersOnerisi(a.sinif, a.hedef, a.alan),
      if (_aGrubu) ...kpssADersleri,
    }.toList();
    final sekmeler = secilebilirSekmeler(a.hedef, a.sinif);
    final gizliSayisi = sekmeler.where((s) => a.gizli.contains(s.$1)).length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DropdownButtonFormField<String>(
          value: grades.contains(a.sinif) ? a.sinif : null,
          isExpanded: true,
          decoration: const InputDecoration(
              labelText: 'Sınıfın / durumun', border: OutlineInputBorder()),
          items: grades.map((g) => DropdownMenuItem(value: g, child: Text(g))).toList(),
          onChanged: (v) => setState(() {
            a.sinif = v ?? a.sinif;
            a.hedef = hedefOnerisi(a.sinif);
            a.alan = a.hedef == 'YKS' ? 'SAY' : (_kpssVar(a.hedef) ? 'Lisans' : '');
            _dersleriYenile();
          }),
        ),
        const SizedBox(height: 16),
        const Text('Hangi sınava hazırlanıyorsun?', style: TextStyle(fontWeight: FontWeight.w700)),
        const SizedBox(height: 6),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (final h in hedefSinavlar)
              ChoiceChip(
                avatar: Icon(h.$3, size: 18),
                label: Text(h.$2),
                selected: a.hedef == h.$1,
                onSelected: (_) => setState(() {
                  a.hedef = h.$1;
                  a.alan = h.$1 == 'YKS' ? 'SAY' : (_kpssVar(h.$1) ? 'Lisans' : '');
                  a.kpssGrup = '';
                  _dersleriYenile();
                }),
              ),
          ],
        ),
        const SizedBox(height: 8),
        const Text('ALES, KPSS ve Adalet birlikte seçilebilir:', style: TextStyle(fontSize: 12)),
        const SizedBox(height: 4),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (final b in birlesikHedefler)
              FilterChip(
                label: Text(b.$2),
                selected: birlesikMi(a.hedef) && hedefParcalari(a.hedef).contains(b.$1),
                onSelected: (v) => _birlesikSec(b.$1, v),
              ),
          ],
        ),
        if (a.hedef == 'YKS' || _kpssVar(a.hedef)) ...[
          const SizedBox(height: 12),
          Text(a.hedef == 'YKS' ? 'Puan türün (alan)' : 'KPSS düzeyi',
              style: const TextStyle(fontWeight: FontWeight.w700)),
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            children: [
              for (final x in a.hedef == 'YKS' ? yksAlanlari : kpssDuzeyleri)
                ChoiceChip(
                  label: Text(x),
                  selected: a.alan == x,
                  onSelected: (_) => setState(() {
                    a.alan = x;
                    if (a.hedef == 'YKS') {
                      _dersleriYenile();
                    } else {
                      _aDersleriniAyikla();
                    }
                  }),
                ),
            ],
          ),
        ],
        if (_kpssVar(a.hedef) && a.alan == 'Lisans') ...[
          const SizedBox(height: 12),
          const Text('KPSS grubu', style: TextStyle(fontWeight: FontWeight.w700)),
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            children: [
              for (final g in const ['A', 'B'])
                FilterChip(
                  label: Text('$g Grubu'),
                  selected: a.kpssGrup.contains(g),
                  onSelected: (v) => _grupSec(g, v),
                ),
            ],
          ),
          const SizedBox(height: 4),
          const Text(
            'A Grubu: uzman, müfettiş ve denetçi yardımcılığı gibi kariyer kadroları. Genel '
            'yetenek ve genel kültüre ek olarak alan bilgisi testleri vardır; alan derslerini '
            'aşağıdan seç.\n'
            'B Grubu: mühendis, memur ve diğer kadrolar (KPSSP3). Yalnız genel yetenek ve '
            'genel kültür sorulur.',
            style: TextStyle(fontSize: 12),
          ),
        ],
        if (birlesikMi(a.hedef))
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Basılı kitap da kullanıyorum'),
            subtitle: const Text('Kapalıyken kitap sekmeleri gizlenir; dersler ve testler '
                'Ders Çalış sekmesindedir.'),
            value: a.kitapKullan,
            onChanged: (v) => setState(() => a.kitapKullan = v),
          ),
        const SizedBox(height: 16),
        DropdownButtonFormField<int?>(
          value: a.dogumYili,
          isExpanded: true,
          decoration: const InputDecoration(
              labelText: 'Doğum yılın (isteğe bağlı)', border: OutlineInputBorder()),
          items: [
            const DropdownMenuItem<int?>(value: null, child: Text('Belirtmek istemiyorum')),
            for (var y = yil - 5; y >= yil - 50; y--)
              DropdownMenuItem<int?>(value: y, child: Text('$y  (${yil - y} yaş)')),
          ],
          onChanged: (v) => setState(() => a.dogumYili = v),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            const Expanded(
              child: Text('Derslerin', style: TextStyle(fontWeight: FontWeight.w700)),
            ),
            TextButton(
              onPressed: () => setState(_dersleriYenile),
              child: const Text('Önerilene dön'),
            ),
          ],
        ),
        const Text('Seçtiğin dersler ödev, kitap ve plan ekranlarında listelenir.',
            style: TextStyle(fontSize: 12)),
        const SizedBox(height: 6),
        Wrap(
          spacing: 6,
          runSpacing: 4,
          children: [
            for (final d in tumDersler)
              FilterChip(
                label: Text(d),
                selected: a.dersler.contains(d),
                onSelected: (v) => setState(() {
                  a.dersler = v
                      ? [...a.dersler, d]
                      : a.dersler.where((x) => x != d).toList();
                }),
              ),
            ActionChip(
              avatar: const Icon(Icons.add, size: 18),
              label: const Text('Ders ekle'),
              onPressed: _dersEkle,
            ),
          ],
        ),
        if (widget.sekmeler) ...[
          const SizedBox(height: 16),
          ExpansionTile(
            tilePadding: EdgeInsets.zero,
            title: const Text('Görünecek bölümler', style: TextStyle(fontWeight: FontWeight.w700)),
            subtitle: Text(gizliSayisi == 0 ? 'Hepsi açık' : '$gizliSayisi bölüm gizli'),
            children: [
              for (final s in sekmeler)
                SwitchListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  title: Text(s.$2),
                  value: !a.gizli.contains(s.$1),
                  onChanged: (v) => setState(() {
                    a.gizli = v
                        ? a.gizli.where((x) => x != s.$1).toList()
                        : [...a.gizli, s.$1];
                  }),
                ),
            ],
          ),
        ],
      ],
    );
  }
}

/// Öğrencinin kendi profilini oluşturduğu tam ekran (ana sayfadan).
class OgrenciProfilOlusturEkrani extends StatefulWidget {
  const OgrenciProfilOlusturEkrani({super.key, required this.me});
  final AppUser me;

  @override
  State<OgrenciProfilOlusturEkrani> createState() => _OgrenciProfilOlusturEkraniState();
}

class _OgrenciProfilOlusturEkraniState extends State<OgrenciProfilOlusturEkrani> {
  late final _ad = TextEditingController(text: widget.me.name);
  final _ayar = OgrenciAyarlari.yeni();
  bool _mesgul = false;

  @override
  void dispose() {
    _ad.dispose();
    super.dispose();
  }

  /// Dönemli hedeflerde (ALES + KPSS ...) bu haftanın ve gelecek haftanın planı
  /// hazır gelsin. Plan yazılamazsa profil yine de açılır.
  Future<void> _ilkPlanlar(String sid) async {
    if (calismaDonemi(_ayar.hedef, DateTime.now()) == null) return;
    try {
      final takip = TakipDersleri.ayarlardan(_ayar.hedef, _ayar.sinif, _ayar.alan, _ayar.dersler);
      final bu = haftaBasi(DateTime.now());
      for (final h in [bu, DateTime(bu.year, bu.month, bu.day + 7)]) {
        final p = PlanMotoru(
          sorular: const [],
          denemeler: const [],
          takip: takip,
          hafta: h,
        ).uret(haftaAnahtari(h), TakipDb.varsayilanMusaitlik);
        await TakipDb.planKaydet(sid, widget.me, p);
      }
    } catch (_) {
      // Plan sekmesinden elle hazırlanabilir.
    }
  }

  Future<void> _kaydet() async {
    final ad = _ad.text.trim();
    if (ad.isEmpty) {
      showInfo(context, 'Adını yaz.');
      return;
    }
    setState(() => _mesgul = true);
    final nav = Navigator.of(context);
    final ok = await runSafe(
      context,
      () async {
        final sid = await Db.createOwnProfile(widget.me,
            name: ad, grade: _ayar.sinif, ayarlar: _ayar.toMap());
        await _ilkPlanlar(sid);
      },
      success: 'Profilin hazır.',
    );
    if (ok) {
      nav.pop();
    } else if (mounted) {
      setState(() => _mesgul = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Profilini oluştur')),
      body: ListView(
        padding: EdgeInsets.fromLTRB(20, 16, 20, 32 + MediaQuery.viewPaddingOf(context).bottom),
        children: [
          TextField(
            controller: _ad,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(labelText: 'Adın Soyadın', border: OutlineInputBorder()),
          ),
          const SizedBox(height: 16),
          OgrenciAyarFormu(ayarlar: _ayar),
          const SizedBox(height: 20),
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(50)),
            onPressed: _mesgul ? null : _kaydet,
            child: const Text('Başla'),
          ),
        ],
      ),
    );
  }
}

/// Sonradan düzenleme (öğrenci ekranından).
class OgrenciAyarSheet extends StatefulWidget {
  const OgrenciAyarSheet({super.key, required this.student});
  final Student student;

  @override
  State<OgrenciAyarSheet> createState() => _OgrenciAyarSheetState();
}

class _OgrenciAyarSheetState extends State<OgrenciAyarSheet> {
  late final _ayar = OgrenciAyarlari.ogrenciden(widget.student);
  bool _mesgul = false;

  @override
  Widget build(BuildContext context) {
    return SheetFrame(
      title: 'Sınav, dersler ve bölümler',
      children: [
        OgrenciAyarFormu(ayarlar: _ayar),
        const SizedBox(height: 16),
        FilledButton(
          style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
          onPressed: _mesgul
              ? null
              : () async {
                  setState(() => _mesgul = true);
                  final nav = Navigator.of(context);
                  final ok = await runSafe(context, () async {
                    await Db.updateStudent(widget.student.id,
                        name: widget.student.name, grade: _ayar.sinif);
                    await Db.updateStudentAyarlar(widget.student.id, _ayar.toMap());
                  }, success: 'Kaydedildi.');
                  if (ok) {
                    nav.pop();
                  } else if (mounted) {
                    setState(() => _mesgul = false);
                  }
                },
          child: const Text('Kaydet'),
        ),
      ],
    );
  }
}
