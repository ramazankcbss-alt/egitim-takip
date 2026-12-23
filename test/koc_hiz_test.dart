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

  test('Grup ödevi derslere ayrılır, duyuru tek madde olur', () {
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
    expect(m.tur, 'liste');
    expect(m.eksik, isFalse);
    expect(m.maddeler, [
      'Matematik: Köklü sayılar test 1-4',
      'Fen Bilimleri: Sayfa 20-25',
      'Türkçe: Mutlaka 2 deneme',
    ]);
    final d = grupMesajiCoz('$_kutu\n🟢 YARIN DERS SAATİ\n10.00 OLARAK DEĞİŞTİ')!;
    expect(d.tur, 'duyuru');
    expect(d.eksik, isTrue);
    expect(d.maddeler.single, 'Yarın ders saati 10.00 olarak değişti');
    expect(grupMesajiCoz('TAMAM'), isNull);
    expect(grupMesajiCoz('<Medya dahil edilmedi>'), isNull);
  });

  test('Alt alta yazılan dersler ortak ödevi paylaşır, tekrarlar teke iner', () {
    final m = grupMesajiCoz('''$_kutu
🟢 SORU
      BANKALARINI
      TAMAMLA ‼️
🟢 SORU
      BANKALARINI
      TAMAMLA ‼️
🟢 SORU
      BANKALARINI
      TAMAMLA ‼️

🅿️ TÜRKÇE
🅿️ FEN BİLİMLERİ
🅿️ İNKILAP TARİHİ

SORU
BANKALARINDAKİ

🟨 EKSİK
🟨 EKSİK
🟩 YARIM KALAN
🟩 YARIM KALAN

TESTLERİ BİTİR.
$_kutu''')!;
    expect(m.tur, 'liste');
    expect(m.maddeler, [
      for (final d in ['Türkçe', 'Fen Bilimleri', 'T.C. İnkılap Tarihi'])
        '$d: Soru bankalarındaki eksik yarım kalan testleri bitir.',
    ]);
    expect(tekrarsiz(['A', 'B', 'A', 'B', 'C', 'C', 'C']), ['A', 'B', 'C']);
    expect(grupMesajiCoz('ÖDEV KONTROLÜ YARIN YAPILACAKTIR')!.tur, 'duyuru');
  });

  test('Gün gün haftalık plan ve ait olduğu hafta', () {
    final m = grupMesajiCoz('''🟢 HAFTALIK PLAN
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
