import 'package:cloud_firestore/cloud_firestore.dart';

import '../lgs.dart';
import '../models.dart';

/// Süreli mini test sonucu.
class HizTesti {
  HizTesti({
    required this.id,
    required this.tarih,
    required this.ders,
    required this.sureSn,
    required this.hedefDk,
    required this.sonuc,
    this.yavas = const [],
    this.createdBy = '',
  });

  final String id;
  final DateTime tarih;
  final String ders;
  final int sureSn;
  final int hedefDk;
  final Dyb sonuc;

  /// 3 dakikayı geçen soruların numaraları.
  final List<int> yavas;
  final String createdBy;

  bool get yetisti => sureSn <= hedefDk * 60;

  factory HizTesti.fromDoc(DocumentSnapshot<Map<String, dynamic>> d) {
    final m = d.data() ?? const <String, dynamic>{};
    final t = m['tarih'];
    final y = m['yavas'];
    int n(dynamic v) => v is num ? v.toInt() : 0;
    return HizTesti(
      id: d.id,
      tarih: t is Timestamp ? t.toDate() : DateTime.now(),
      ders: '${m['ders'] ?? 'Matematik'}',
      sureSn: n(m['sureSn']),
      hedefDk: n(m['hedefDk']),
      sonuc: Dyb.fromMap(m['sonuc']),
      yavas: y is List ? y.whereType<num>().map((e) => e.toInt()).toList() : const [],
      createdBy: '${m['createdBy'] ?? ''}',
    );
  }
}

const hizSoru = 10;
const hizIlkHedef = 25;
const hizEnAzHedef = 15;

/// 10 soruluk testin bu haftaki hedef süresi (dakika). Geçen her haftada en az
/// 3 test varsa: doğruluk yüksek ve süre yetiyorsa kısalır, doğruluk düşükse
/// uzar. Böylece hız, doğruluk bozulmadan artar.
int hedefDakika(List<HizTesti> testler, String ders, DateTime simdi) {
  final haftalar = <DateTime, List<HizTesti>>{};
  for (final t in testler) {
    if (t.ders == ders && t.sonuc.toplam > 0) {
      (haftalar[haftaBasi(t.tarih)] ??= []).add(t);
    }
  }
  final bu = haftaBasi(simdi);
  var hedef = hizIlkHedef;
  for (final h in haftalar.keys.toList()..sort()) {
    final l = haftalar[h]!;
    if (!h.isBefore(bu) || l.length < 3) continue;
    final basari = l.fold<double>(0, (a, t) => a + t.sonuc.basari) / l.length;
    final dk = l.fold<double>(0, (a, t) => a + t.sureSn / 60 * hizSoru / t.sonuc.toplam) / l.length;
    if (basari < 0.5) {
      hedef += 1;
    } else if (basari >= 0.7 && dk <= hedef) {
      hedef -= basari >= 0.85 ? 2 : 1;
    }
    hedef = hedef.clamp(hizEnAzHedef, hizIlkHedef);
  }
  return hedef;
}

/// Boş bırakılan soruları süresiz çözme denemesinin sonucu.
bool sorunSureMi(int bos, int cozulen) => bos > 0 && cozulen * 3 >= bos * 2;

/// 80 dakikalık sayısal bölümün turları.
const provaTurlari = <(String, int, String)>[
  ('Fen Bilimleri', 30, 'Takıldığın soruyu işaretle ve geç.'),
  ('Matematik 1. tur', 25,
      'Yalnızca hemen çözebildiklerini yap. 1 dakikada yolu göremezsen işaretle, geç.'),
  ('Matematik 2. tur', 20, 'İşaretlediklerine dön, kolay görünenden başla.'),
  ('Son kontrol', 5, 'Kodlamayı kontrol et. Şıkları eleyemediğin soruyu boş bırak.'),
];

int get provaToplamDk => provaTurlari.fold(0, (a, t) => a + t.$2);

/// Geçen süreye göre (tur sırası, turda kalan saniye); süre bittiyse sıra = tur sayısı.
(int, int) provaDurumu(int gecenSn) {
  var son = 0;
  for (var i = 0; i < provaTurlari.length; i++) {
    son += provaTurlari[i].$2 * 60;
    if (gecenSn < son) return (i, son - gecenSn);
  }
  return (provaTurlari.length, 0);
}

String dakikaSaniye(int sn) =>
    '${sn ~/ 60}:${(sn % 60).toString().padLeft(2, '0')}';

class HizDb {
  HizDb._();

  static CollectionReference<Map<String, dynamic>> _sub(String sid, String ad) =>
      FirebaseFirestore.instance.collection('students').doc(sid).collection(ad);

  static String gunId(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  static Stream<List<HizTesti>> testler(String sid) => _sub(sid, 'hizTestleri')
      .orderBy('tarih', descending: true)
      .limit(300)
      .snapshots()
      .map((s) => s.docs.map(HizTesti.fromDoc).toList());

  static Future<void> testKaydet(String sid, AppUser me, HizTesti t) =>
      _sub(sid, 'hizTestleri').add({
        'tarih': Timestamp.fromDate(t.tarih),
        'ders': t.ders,
        'sureSn': t.sureSn,
        'hedefDk': t.hedefDk,
        'sonuc': t.sonuc.toMap(),
        'yavas': t.yavas,
        'createdBy': me.uid,
        'createdAt': Timestamp.now(),
      });

  static Future<void> testSil(String sid, String id) => _sub(sid, 'hizTestleri').doc(id).delete();

  static Stream<Map<String, dynamic>> _belge(String sid, String kol, String id) =>
      _sub(sid, kol).doc(id).snapshots().map((d) => d.data() ?? const <String, dynamic>{});

  static Future<void> _yaz(
      String sid, AppUser me, String kol, String id, Map<String, dynamic> veri) async {
    final ref = _sub(sid, kol).doc(id);
    if ((await ref.get()).exists) {
      await ref.update({...veri, 'updatedAt': Timestamp.now()});
    } else {
      await ref.set({...veri, 'createdBy': me.uid, 'createdAt': Timestamp.now()});
    }
  }

  /// Günün işaretleri: {'islem': bool, 'defter': bool}
  static Stream<Map<String, dynamic>> gun(String sid, DateTime d) =>
      _belge(sid, 'hizGunleri', gunId(d));

  static Future<void> gunIsaretle(
          String sid, AppUser me, DateTime d, String alan, bool v) =>
      _yaz(sid, me, 'hizGunleri', gunId(d), {alan: v});

  /// Boş soru denemesi: {'bos': int, 'cozulen': int, 'tarih': Timestamp}
  static Stream<Map<String, dynamic>> teshis(String sid) => _belge(sid, 'ayarlar', 'bosTeshis');

  static Future<void> teshisKaydet(String sid, AppUser me, int bos, int cozulen) =>
      _yaz(sid, me, 'ayarlar', 'bosTeshis',
          {'bos': bos, 'cozulen': cozulen, 'tarih': Timestamp.now()});
}
