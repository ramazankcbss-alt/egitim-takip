import 'package:egitim_takip/lgs.dart';
import 'package:egitim_takip/services/hiz_calismasi.dart';
import 'package:egitim_takip/services/koc_notlari.dart';
import 'package:flutter_test/flutter_test.dart';

// Uydurma örnek metin (gerçek kişi ya da mesaj değildir).
const _kutu = '🟥🟥🟥🟥🟥🟥🟥🟥';
const _analiz = '''$_kutu
$_kutu

🟪 ÖRNEK ÖĞRENCİ

🟩 KOÇLUK
      DERSİ

🟪 ANALİZİ

SONUCUNA GÖRE :
1- İLK MADDE BİRİNCİ CÜMLE. IŞIK KONUSU TEKRAR EDİLECEK. 

2-İKİNCİ MADDE 1 VE 3.ÜNİTE.
   
10-ÜÇÜNCÜ
MADDE.



$_kutu
$_kutu''';

HizTesti _t(DateTime t, int dk, int d) => HizTesti(
    id: '', tarih: t, ders: 'Matematik', sureSn: dk * 60, hedefDk: 25, sonuc: Dyb(d, 10 - d, 0));

void main() {
  test('Koç analizi maddelere ayrılır', () {
    final m = kocMesajiCoz(_analiz)!;
    expect(m.tur, 'analiz');
    expect(m.eksik, isFalse);
    expect(m.maddeler, [
      'İlk madde birinci cümle. Işık konusu tekrar edilecek.',
      'İkinci madde 1 ve 3.ünite.',
      'Üçüncü madde.',
    ]);
  });

  test('Bildirimde kesilen mesaj eksik işaretlenir', () {
    final m = kocMesajiCoz(_analiz.substring(0, _analiz.indexOf('VE 3.')))!;
    expect(m.eksik, isTrue);
    expect(m.maddeler.length, 2);
  });

  test('Devamsızlık, ödev ve ilgisiz mesajlar', () {
    expect(kocMesajiCoz('ÖRNEK BUGÜN\n🟩 DERSLERE\nKATILMAMIŞTIR.')!.tur, 'devamsizlik');
    expect(kocMesajiCoz('🟪 ANALİZİ\nSONUCUNA GÖRE :\nDERSE KATILIM SAĞLAMAMIŞTIR. ')!.tur,
        'devamsizlik');
    expect(kocMesajiCoz('🟢 ÖDEVİ   🟢 ÖDEVİ\n  EKSİK.   EKSİK')!.tur, 'odev');
    expect(kocMesajiCoz('🟢 KOÇLUK DERSİ SAAT 10.00’DA.'), isNull);
    expect(kocMesajiCoz('MERHABA.'), isNull);
  });

  test('Dışa aktarılan sohbet ayrılır', () {
    final l = sohbetAyir('1.02.2026 20:37 - Mesajlar şifrelidir. *Daha fazla bilgi*\n'
        '2.02.2026 12:34 - Örnek Koç: $_analiz\n'
        '2.02.2026 12:40 - Örnek Veli: Teşekkürler');
    expect(l.length, 2);
    expect(l.first.$1, DateTime(2026, 2, 2, 12, 34));
    expect(kocMesajiCoz(l.first.$2)!.maddeler.length, 3);
    final k = sohbetAyir('[23.12 12:34] Örnek Koç: merhaba', simdi: DateTime(2027, 1, 2));
    expect(k.single.$1, DateTime(2026, 12, 23, 12, 34));
    expect(sohbetAyir(_analiz), isEmpty);
  });

  test('Grup: ders ödevleri', () {
    String tek(String m) {
      final c = grupMesajiCoz(m)!;
      expect(c.tur, 'liste');
      return c.maddeler.single;
    }

    expect(tek('7-A TÜRKÇE ÖDEV: ÖRNEK KONUSU BİTECEK.\nTÜM SORULAR ÇÖZÜLECEK.'),
        'Türkçe: Örnek konusu bitecek. Tüm sorular çözülecek.');
    expect(tek('7/A MATEMATİK ÖDEVİ ÖRNEK DENEME İLK 5'), 'Matematik: Örnek deneme ilk 5');
    expect(tek('I 7/A İNGİLİZCE ÖDEVİ KELİMELER'), 'İngilizce: Kelimeler');
    expect(tek('7/A İNKILAP TARİHİ ÖDEVİ : ⏳SAYFA 15-54 ARASI'),
        'T.C. İnkılap Tarihi: Sayfa 15-54 arası');
    expect(tek('FEN BİLİMLERİ ÖDEVLERİ :'), startsWith('Fen Bilimleri: Ödev grupta'));
    final m = grupMesajiCoz('''$_kutu
🟢 HAFTALIK ÖDEVLER
🟪 MATEMATİK
KÖKLÜ SAYILAR TEST 1-4
🟪 FEN BİLİMLERİ: SAYFA 20-25
3- TÜRKÇE
🔴 MUTLAKA
🔴 MUTLAKA
2 DENEME ‼️
$_kutu''')!;
    expect(m.maddeler, [
      'Matematik: Köklü sayılar test 1-4',
      'Fen Bilimleri: Sayfa 20-25',
      'Türkçe: Mutlaka 2 deneme',
    ]);
  });

  test('Grup: kontrol listesinden yalnızca öğrenci alınır', () {
    const liste = '7-A SINIFI FEN BİLİMLERİ ÖDEV KONTROLÜ\n'
        '1- BİRİNCİ KİŞİ YAPTI\n2- İKİNCİ KİŞİ YAPMADI\n'
        '3- ÖRNEK ÖĞRENCİ KİTAP YOK\n4-DÖRDÜNCÜ KİŞİ EKSİK';
    final m = grupMesajiCoz(liste, ad: 'Örnek Öğrenci')!;
    expect(m.tur, 'kontrol');
    expect(m.maddeler, ['Fen Bilimleri: Kitap yok']);
    expect(m.metin.contains('KİŞİ'), isFalse);
    expect(grupMesajiCoz(liste, ad: 'Başka Biri'), isNull);
    final t = grupMesajiCoz(
        '7/A SINIFI TC İNKILÂP TARİHİ DERSİ SAYFA 1-15 ARASINDAKİ TESTLERİN ÖDEV KONTROLÜ '
        '1- BİRİNCİ KİŞİ YAPTI 2- İKİNCİ KİŞİ YAPTI 3- ÖRNEK ÖĞRENCİ YAPTI',
        ad: 'Örnek Öğrenci')!;
    expect(t.maddeler, ['T.C. İnkılap Tarihi: Yaptı']);
  });

  test('Grup ödevi koç ödevinden ayrılır', () {
    expect(grupOdeviMi('Türkçe: Test 5', kocOdevAciklama), isTrue);
    expect(grupOdeviMi('x', grupOdevAciklama), isTrue);
    expect(grupOdeviMi('Deyimler her gün çözülmeli.', kocOdevAciklama), isFalse);
  });

  test('Ödev kontrol özeti: eksiği çok olan ders önce', () {
    expect(
        kontrolOzeti([
          'Fen Bilimleri: Yaptı',
          'Türkçe: Yapmadı',
          'Türkçe: Yaptı',
          'Matematik: Kitap yok',
          'Matematik: Eksik yaptı',
        ]),
        [('Matematik', 0, 2), ('Türkçe', 1, 2), ('Fen Bilimleri', 1, 1)]);
  });

  test('Grup: hatırlatmalar ödev sayılmaz, tekrarlar teke iner', () {
    for (final m in [
      'HATIRLATMA\nÖDEVLERİ EKSİK OLAN ÖĞRENCİLERİMİZ KURSTA KALACAK.',
      'ÖDEVLERİMİZİ BİTİRDİKTEN SONRA MUTLAKA KONTROL EDELİM.',
      'SEVGİLİ ÖĞRENCİLERİMİZ, HAFTALIK ÖDEVLERİMİZİ BİTİRELİM.',
      '$_kutu\n🟢 SORU\nBANKALARINI\nTAMAMLA\n🅿️ TÜRKÇE\n🅿️ MATEMATİK\nEKSİK TESTLERİ ÇÖZ\n$_kutu',
    ]) {
      expect(grupMesajiCoz(m)!.tur, 'duyuru', reason: m);
    }
    expect(tekrarsiz(['A', 'B', 'A', 'B', 'C', 'C', 'C']), ['A', 'B', 'C']);
    expect(grupMesajiCoz('🟢 YARIN\n🟢 YARIN\nDERS 10.00 OLARAK DEĞİŞTİ')!.maddeler.single,
        'Yarın ders 10.00 olarak değişti');
    expect(grupMesajiCoz('TAMAM'), isNull);
    expect(grupMesajiCoz('<Medya dahil edilmedi>'), isNull);
  });

  test('Gün gün haftalık plan ve ait olduğu hafta', () {
    final m = planMesajiCoz('''🟢 HAFTALIK PLAN
PAZARTESİ: MATEMATİK 20 SORU
🟪 SALI
FEN TEKRARI
CUMARTESİ GÜNÜ - DENEME
PAZAR''')!;
    expect(m.tur, 'plan');
    expect(m.maddeler, [
      'Pazartesi: Matematik 20 soru',
      'Salı: Fen tekrarı',
      'Cumartesi: Deneme',
    ]);
    expect(planMesajiCoz('CUMARTESİ\nPAZAR\nGÜNLERİ KONTROL'), isNull);
    final pazar = DateTime(2026, 12, 20, 19, 25);
    expect(kocHaftasi('liste', pazar), DateTime(2026, 12, 21));
    expect(kocHaftasi('analiz', pazar), DateTime(2026, 12, 14));
    expect(kocHaftasi('liste', DateTime(2026, 12, 23)), DateTime(2026, 12, 21));
  });

  test('Hedef süre doğruluğa göre değişir', () {
    final h1 = DateTime(2026, 12, 7), h2 = DateTime(2026, 12, 14), simdi = DateTime(2026, 12, 23);
    expect(hedefDakika([], 'Matematik', simdi), 25);
    final iyi = [for (var i = 0; i < 3; i++) _t(h1.add(Duration(days: i)), 23, 9)];
    expect(hedefDakika(iyi, 'Matematik', simdi), 23);
    final kotu = [for (var i = 0; i < 3; i++) _t(h2.add(Duration(days: i)), 20, 4)];
    expect(hedefDakika([...iyi, ...kotu], 'Matematik', simdi), 24);
    expect(hedefDakika(iyi.take(2).toList(), 'Matematik', simdi), 25);
  });

  test('Prova turları ve boş soru denemesi', () {
    expect(provaToplamDk, 80);
    expect(provaDurumu(0), (0, 1800));
    expect(provaDurumu(1800), (1, 1500));
    expect(provaDurumu(4800), (4, 0));
    expect(sorunSureMi(9, 6), isTrue);
    expect(sorunSureMi(9, 5), isFalse);
  });
}
