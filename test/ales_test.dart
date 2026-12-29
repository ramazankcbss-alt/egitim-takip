import 'package:egitim_takip/osym.dart';
import 'package:egitim_takip/screens/ogrenci_profil.dart';
import 'package:egitim_takip/services/oneri_motoru.dart' show osymKonuDersi;
import 'package:egitim_takip/services/osym_ayristirici.dart';
import 'package:egitim_takip/services/plan_motoru.dart';
import 'package:egitim_takip/services/takip_dersleri.dart';
import 'package:egitim_takip/calisma_donemi.dart';
import 'package:egitim_takip/ozel_sinav.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('ALES tanımı ve birleşik hedef', () {
    expect(osymTuru('ALES')!.toplamSoru, 100);
    expect(sinavGruplari('ALES_KPSS'), {'ALES', 'KPSS'});
    expect(sinavGruplari('LGS'), isEmpty);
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

  group('ALES + KPSS + Adalet', () {
    const h = 'ALES_KPSS_ADL';
    final dersler = dersOnerisi('Mezun', h, 'Lisans');
    final takip = TakipDersleri.ayarlardan(h, 'Mezun', 'Lisans', dersler);
    const musait = [90, 90, 90, 90, 60, 180, 120];
    Map<String, int> plan(DateTime hafta) {
      final p = PlanMotoru(sorular: [], denemeler: [], takip: takip, hafta: hafta, simdi: hafta)
          .uret('x', musait);
      final m = <String, int>{};
      for (final b in p.gunler.expand((g) => g)) {
        m[b.ders] = (m[b.ders] ?? 0) + b.dakika;
        expect(b.konu, isNotEmpty, reason: b.ders);
      }
      expect(m.values.fold<int>(0, (a, b) => a + b), greaterThan(600));
      return m;
    }

    test('dersler ve konular', () {
      expect(dersler.toSet().length, 11);
      for (final d in dersler) {
        expect(takip.konular[d], isNotEmpty, reason: d);
      }
      expect(takip.konular['Anayasa Hukuku (AÖF)']!.first, 'Ünite 1');
      expect(takip.konular['Tarih'], contains('Kurtuluş Savaşı'));
      for (final g in [DateTime(2027, 1, 4), DateTime(2027, 6, 7), DateTime(2027, 8, 30)]) {
        for (final d in calismaDonemi(h, g)!.agirliklar.keys) {
          expect(dersler, contains(d));
        }
      }
    });

    test('ağırlık döneme göre değişir', () {
      final kis = plan(DateTime(2027, 1, 4));
      expect(kis['Matematik']!, greaterThan(kis['Tarih']!));
      expect(kis.containsKey('Ceza Hukuku Bilgisi (AÖF)'), isFalse);
      final yaz = plan(DateTime(2027, 6, 7));
      expect(yaz.keys, containsAll(aofAdaletDersleri));
      expect(yaz['Ceza Hukuku Bilgisi (AÖF)']!, greaterThan(yaz['Matematik']!));
      final eylul = plan(DateTime(2027, 8, 30));
      expect(eylul.keys.any((d) => d.endsWith('(AÖF)')), isFalse);
      expect(plan(DateTime(2027, 10, 4)).length, 11);
    });

    test('takvim', () {
      expect(siradakiSinavlar(h, DateTime(2026, 12, 30)).map((s) => s.grup), ['ALES', 'AOF', 'KPSS']);
    });

    test('LGS planı aynı kalır', () {
      final p = PlanMotoru(sorular: [], denemeler: []).uret('x', musait);
      expect(p.gunler.expand((g) => g).map((b) => b.ders), contains('Fen Bilimleri'));
    });
  });

  test('Görünecek bölümler hedefe göre', () {
    Set<String> ids(String h, String s) => {for (final x in secilebilirSekmeler(h, s)) x.$1};
    final ben = ids('ALES_KPSS_ADL', 'Üniversite Mezunu');
    for (final x in ['ags', 'hiz', 'okul']) {
      expect(ben, isNot(contains(x)));
    }
    expect(ben, containsAll(['plan', 'program', 'soru', 'oneriler']));
    expect(ids('AGS', 'Üniversite Mezunu'), contains('ags'));
    expect(ids('LGS', '8. Sınıf'), containsAll(['hiz', 'okul']));
  });

  test('Sonradan eklenen ders her dönemde plana girer', () {
    const h = 'ALES_KPSS_ADL';
    final t = TakipDersleri.ayarlardan(h, 'Mezun', 'Lisans',
        [...dersOnerisi('Mezun', h, 'Lisans'), 'İngilizce', 'Borçlar Hukuku (AÖF)']);
    expect(t.konular['Borçlar Hukuku (AÖF)']!.first, 'Ünite 1');
    for (final g in [DateTime(2027, 1, 4), DateTime(2027, 6, 7), DateTime(2027, 8, 30)]) {
      final p = PlanMotoru(sorular: [], denemeler: [], takip: t, hafta: g, simdi: g)
          .uret('x', [90, 90, 90, 90, 60, 180, 120]);
      final d = p.gunler.expand((x) => x).map((b) => b.ders).toSet();
      expect(d, containsAll(['İngilizce', 'Borçlar Hukuku (AÖF)']));
    }
  });

  group('Kendi sınavlarım', () {
    const h = 'ALES_KPSS_ADL';
    final dersler = dersOnerisi('Mezun', h, 'Lisans');
    final hafta = DateTime(2027, 1, 4);
    Map<String, int> plan(List<OzelSinav> ozel, [DateTime? g]) {
      final t = TakipDersleri.ayarlardan(h, 'Mezun', 'Lisans', dersler, ozel: ozel);
      final p = PlanMotoru(
              sorular: [], denemeler: [], takip: t, hafta: g ?? hafta, simdi: g ?? hafta)
          .uret('x', [90, 90, 90, 90, 60, 180, 120]);
      final m = <String, int>{};
      for (final b in p.gunler.expand((x) => x)) {
        m[b.ders] = (m[b.ders] ?? 0) + b.dakika;
      }
      return m;
    }

    OzelSinav tarihli(DateTime t) => OzelSinav(
        ad: 'Deneme', tarih: t, dersler: const [OzelDers('Özel Ders', ['Konu 1', 'Konu 2'])]);

    test('kayıt gidiş dönüş', () {
      for (final s in [...ozelSinavSablonlari, tarihli(DateTime(2027, 5, 9))]) {
        final y = OzelSinav.listeden([s.toMap()]).single;
        expect(y.toMap(), s.toMap());
      }
      expect(OzelSinav.listeden([null, 5, {'ad': ''}]), isEmpty);
      final adlar = [for (final s in ozelSinavSablonlari) ...s.dersler.map((d) => d.ad)];
      expect(adlar.any(dersler.contains), isFalse);
    });

    test('kapalı şablon planı değiştirmez, ders listesine girer', () {
      expect(plan(ozelSinavSablonlari), plan(const []));
      final t = TakipDersleri.ayarlardan(h, 'Mezun', 'Lisans', dersler, ozel: ozelSinavSablonlari);
      expect(t.konular['Mevzuat (Bitki Koruma)'], hasLength(5));
      final yeni = {for (final s in ozelSinavSablonlari) ...s.dersler.map((d) => d.ad)};
      expect(yeni, hasLength(12));
      expect(t.dersler.length, dersler.length + yeni.length);
      expect(t.konular['Ziraat Alan Bilgisi'], hasLength(10));
    });

    test('yaklaştıkça ağırlık artar, geçince çıkar', () {
      final uzak = plan([tarihli(DateTime(2027, 11, 1))])['Özel Ders']!;
      final yakin = plan([tarihli(DateTime(2027, 1, 20))])['Özel Ders']!;
      expect(yakin, greaterThan(uzak));
      expect(plan([tarihli(DateTime(2027, 1, 3))]).containsKey('Özel Ders'), isFalse);
    });
  });
}
