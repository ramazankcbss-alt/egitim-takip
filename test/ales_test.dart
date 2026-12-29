import 'package:egitim_takip/models.dart';
import 'package:egitim_takip/osym.dart';
import 'package:egitim_takip/screens/ogrenci_profil.dart';
import 'package:egitim_takip/services/oneri_motoru.dart' show osymKonuDersi;
import 'package:egitim_takip/services/osym_ayristirici.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('ALES tanımı ve birleşik hedef', () {
    expect(osymTuru('ALES')!.toplamSoru, 100);
    expect(sinavGruplari('ALES_KPSS'), {'ALES', 'KPSS'});
    expect(sinavGruplari('LGS'), isEmpty);
    expect(grades, isNotEmpty);
  });

  test('ALES ve KPSS konularının hepsi bir derse bağlanır', () {
    final dersler = dersOnerisi('Mezun', 'ALES_KPSS', 'Lisans');
    for (final s in osymSinavlari.where((s) => sinavGruplari('ALES_KPSS').contains(s.grup))) {
      for (final t in s.testler) {
        for (final k in t.konular) {
          expect(osymKonuDersi(t, k, dersler), isNotNull, reason: '${s.id} $k');
        }
      }
    }
    final ales = osymTuru('ALES')!;
    String? d(int i, String k) => osymKonuDersi(ales.testler[i], k, dersler);
    expect(d(0, 'Matematik: Sayısal Mantık'), 'Matematik');
    expect(d(0, 'Geometri: Analitik'), 'Geometri');
    expect(d(1, 'Türkçe: Sözel Mantık'), 'Türkçe');
  });

  test('Sıradaki sınavlar', () {
    final l = siradakiSinavlar('ALES_KPSS', DateTime(2026, 12, 29, 20));
    expect(l.map((s) => s.ad), ['ALES/1', 'KPSS Lisans GY-GK (A Grubu)']);
    expect(siradakiSinavlar('ALES', DateTime(2027, 4, 19)).single.ad, 'ALES/2');
    expect(siradakiSinavlar('LGS', DateTime(2027)), isEmpty);
  });

  test('ÖSYM sayfasından ALES sonucu', () {
    final l = OsymAyristirici.oku([
      ['2026-ALES/2 Sonuç Belgesi'],
      ['Test', 'Doğru', 'Yanlış', 'Boş'],
      ['Sayısal Test', '30', '8', '12'],
      ['Sözel Test', '35', '10', '5'],
      ['SAY', '72,12345'],
    ]);
    final a = l.where((t) => t.tur == 'ALES').single;
    expect(a.testler.keys.toSet(), {'sayisal', 'sozel'});
    expect(a.puanlar['ALES SAY'], closeTo(72.12345, 1e-6));
  });
}
