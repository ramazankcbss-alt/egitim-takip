import 'dart:convert';
import 'dart:io';

import 'package:egitim_takip/osym.dart';
import 'package:egitim_takip/screens/ogrenci_profil.dart';
import 'package:egitim_takip/services/oneri_motoru.dart' show osymKonuDersi;
import 'package:egitim_takip/services/osym_ayristirici.dart';
import 'package:egitim_takip/services/ags_icerik.dart';
import 'package:egitim_takip/services/anahtar_okuyucu.dart';
import 'package:egitim_takip/services/kitapcik.dart';
import 'package:egitim_takip/services/plan_motoru.dart';
import 'package:egitim_takip/services/program_db.dart';
import 'package:egitim_takip/services/seslendirme.dart' show okunus;
import 'package:egitim_takip/calisma_durumu.dart';
import 'package:egitim_takip/screens/modules/ags_tab.dart' show YarimDeneme;
import 'package:egitim_takip/widgets/common.dart' show DersAyari;
import 'package:egitim_takip/widgets/kitap_bulucu.dart' show hazirListeKapsami;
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
      expect(takip.konular['Anayasa Hukuku (AÖF)']!, contains('Yasama'));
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
    expect(ben, contains('hazirlik'));
    expect(ben, isNot(contains('kitaplar')));
    expect(ids('YKS', 'Mezun'), isNot(contains('hazirlik')));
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

  test('Birleşik hedefler', () {
    expect(hedefKodu({'KPSS', 'ADL', 'ALES'}), 'ALES_KPSS_ADL');
    expect(hedefAdi('ALES_KPSS_ADL'), 'ALES + KPSS + Adalet');
    expect(hedefAdi('YKS'), 'YKS');
    expect(sinavGruplari('ADL'), isEmpty);
    expect(birlesikMi('okul') || birlesikMi('') || birlesikMi('AGS'), isFalse);
    expect(dersOnerisi('Mezun', 'ADL', ''), aofAdaletDersleri);
    expect(calismaDonemi('KPSS', DateTime(2027)), isNull);
    expect(calismaDonemi('KPSS_ADL', DateTime(2027))!.ad, contains('Adalet'));
  });

  test('KPSS A ve B grubu', () {
    List<String> g(String grup) =>
        [for (final s in siradakiSinavlar('KPSS', DateTime(2027), kpssGrup: grup)) s.grup];
    expect(g(''), ['KPSS']);
    expect(g('A'), ['KPSS', kpssAGrubu]);
    expect(g('AB'), ['KPSS', kpssAGrubu]);
    expect(g('B'), isEmpty);
    expect(kpssGrubu('Önlisans', 'A'), 'B');
    final a = OgrenciAyarlari(
        sinif: 'Mezun', hedef: 'ALES', alan: '', dersler: const [], kpssGrup: 'A');
    expect(a.toMap()['kpssGrup'], '');
    expect(osymTuru('KPSSA')!.testler, hasLength(10));
    final t = TakipDersleri.ayarlardan('KPSS', 'Mezun', 'Lisans',
        [...dersOnerisi('Mezun', 'KPSS', 'Lisans'), 'Hukuk (KPSS A)']);
    expect(t.konular['Hukuk (KPSS A)'], contains('İdare Hukuku'));
  });

  test('Kitap listesi seçilen sınavlara göre', () {
    DersAyari.sinif = 'Üniversite Mezunu';
    DersAyari.hedef = 'ALES_KPSS_ADL';
    expect(hazirListeKapsami().kaynaklar, ['ALES', 'KPSS', 'Adalet']);
    DersAyari.kpssGrup = 'A';
    DersAyari.ozelSinavlar = [ozelSinavSablonlari.first.ad];
    expect(hazirListeKapsami().kaynaklar, containsAll(['KPSS A', 'Zirai ilaç']));
    DersAyari.kpssGrup = '';
    DersAyari.ozelSinavlar = const [];
    DersAyari.hedef = 'LGS';
    DersAyari.sinif = '8. Sınıf';
    expect(hazirListeKapsami().kaynaklar, ['MEB', 'Tonguç']);
    DersAyari.hedef = '';
    DersAyari.sinif = '';
    final l = jsonDecode(File('assets/sinav_kitaplari.json').readAsStringSync()) as List;
    expect({for (final k in l) k['kaynak']}, {'ALES', 'KPSS', 'KPSS A', 'Adalet', 'Zirai ilaç'});
  });

  test('Hazırlık içeriği: ders, test ve konu adları tanımlarla uyumlu', () {
    final ic = AgsIcerik.oku(
        jsonDecode(File('assets/hazirlik_icerik.json').readAsStringSync()) as Map);
    expect(ic.sorular.length, greaterThan(250));
    for (final s in ic.sorular) {
      final d = ic.ders(s.ders)!;
      if (d.sinav == 'AOF') {
        expect(aofAdaletDersleri, contains(d.takip));
      } else {
        expect(osymTuru(d.sinav)!.test(d.test)!.konular, contains(s.konu), reason: s.id);
      }
    }
    for (final x in ['ALES', 'KPSS', 'AOF']) {
      final d = ic.denemeler.where((d) => d.sinav == x).toList();
      expect(d.length, greaterThanOrEqualTo(2));
      final ids = [for (final y in d) ...y.sorular.map((s) => s.id)];
      expect(ids.toSet().length, ids.length);
      expect(d.every((y) => y.sorular.length >= 20), isTrue);
    }
  });

  group('Çalışan programı', () {
    ProgramEtkinligi is_() => ProgramEtkinligi(
        id: 'is', ad: 'İş', tur: 'is', gunler: [0, 1, 2, 3, 4], bas: 480, bit: 1080, createdBy: '');
    GunAnalizi gun(String zaman, int g, {int kalkis = 330}) => ZamanMotoru(
            [is_()], GunDuzeni.yetiskin.kopya({'calismaZamani': zaman, 'haftaIciKalkis': kalkis}))
        .analiz(g);

    test('tercih edilen saate yerleşir', () {
      expect(gun('aksam', 0).calisma, isNotEmpty);
      expect(gun('aksam', 0).calisma.every((c) => c.bas >= 1080), isTrue);
      expect(gun('sabah', 0).calisma.first.bas, lessThan(480));
      final iki = gun('ikisi', 0).calisma;
      expect(iki.first.bas, lessThan(480));
      expect(iki.last.bas, greaterThan(1080));
      expect(gun('aksam', 0).telefon, isEmpty);
      expect(gun('aksam', 5).calismaDk, inInclusiveRange(150, 180));
    });

    test('kayıt gidiş dönüş ve öğrenci varsayılanı', () {
      final d = GunDuzeni.fromMap(GunDuzeni.yetiskin.toMap());
      expect(d.toMap(), GunDuzeni.yetiskin.toMap());
      expect(GunDuzeni.fromMap(null).toMap(), const GunDuzeni().toMap());
      expect(const GunDuzeni().calismaZamani, '');
    });
  });

  group('Ders Çalış', () {
    final ic = AgsIcerik.oku(
        jsonDecode(File('assets/hazirlik_icerik.json').readAsStringSync()) as Map);

    test('her konunun anlatımı ve testi var', () {
      for (final d in ic.dersler) {
        final l = ic.dersKonulari(d);
        expect(l.map((k) => k.konu.ad).toSet(), d.konular.map((k) => k.ad).toSet());
        for (final k in l) {
          expect(k.anlatim.metin.split(' ').length, greaterThan(80), reason: k.anlatim.id);
          expect(ic.konuSorulari(k).length, greaterThanOrEqualTo(3), reason: k.anlatim.id);
        }
        if (d.sinav == 'AOF') {
          expect([for (final k in d.konular) k.ad, 'Çıkmış sorular'],
              [...aofDersKonulari[d.takip]!, if (!aofDersKonulari[d.takip]!.contains('Çıkmış sorular')) 'Çıkmış sorular']);
        }
      }
    });

    test('plandaki konular anlatıma bağlanır', () {
      const h = 'ALES_KPSS_ADL';
      final t = TakipDersleri.ayarlardan(h, 'Mezun', 'Lisans', dersOnerisi('Mezun', h, 'Lisans'));
      for (final e in t.konular.entries) {
        if (e.key == 'Güncel Bilgiler') continue;
        var tam = 0;
        for (final k in e.value) {
          final b = ic.planKonusu(e.key, k, {'ALES', 'KPSS', 'AOF'});
          expect(b, isNotNull, reason: e.key);
          if (b!.konuAdi == k) tam++;
        }
        expect(tam / e.value.length, greaterThan(0.75), reason: e.key);
      }
      expect(ic.planKonusu('Tarih', 'Kurtuluş Savaşı', {'KPSS'})!.anlatim.metin, contains('Sakarya'));
      expect(ic.planKonusu('Fizik', 'Optik', {'KPSS'}), isNull);
    });

    test('ilerleme kaydı', () {
      var d = const CalismaDurumu().okundu('a').cozuldu({'1': true, '2': false}, anlatim: 'a');
      expect(d.yanlislar, {'2'});
      expect(d.testler['a'], (1, 2));
      d = CalismaDurumu.fromMap(d.toMap()).cozuldu({'2': true});
      expect(d.yanlislar, isEmpty);
      expect(d.okunan, {'a'});
      expect(d.testler['a'], (1, 2));
      expect(CalismaDurumu.fromMap(null).okunan, isEmpty);
    });

    test('okunuş', () {
      expect(okunus('I. İnönü'), 'birinci İnönü');
      expect(okunus('72 = 2³ × 3²'), '72 eşittir 2 küp çarpı 3 kare');
      expect(okunus('%20 artar'), 'yüzde 20 artar');
      expect(okunus('1/2 + 1/3'), '1 bölü 2 artı 1 bölü 3');
      expect(okunus('23 Temmuz - 7 Ağustos'), '23 Temmuz - 7 Ağustos');
    });
  });

  test('Yarım kalan deneme', () {
    final ic = AgsIcerik.oku(
        jsonDecode(File('assets/hazirlik_icerik.json').readAsStringSync()) as Map);
    final d = ic.denemeler.firstWhere((d) => d.sinav == 'ALES');
    expect(d.sorular, hasLength(100));
    expect(d.dakika, 150);
    final c = List<int?>.filled(100, null)..[3] = 2;
    final y = YarimDeneme(c, 7, 600, YarimDeneme.anahtarOf(d.sorular));
    final o = YarimDeneme.oku(y.toMap(), d.sorular)!;
    expect((o.cevaplar[3], o.cevaplar[4], o.sira, o.kalan), (2, null, 7, 600));
    expect(YarimDeneme.oku(y.toMap(), ic.denemeler.last.sorular), isNull);
    expect(YarimDeneme.oku(null, d.sorular), isNull);
  });

  group('Çıkmış soru kitapçığı', () {
    test('liste', () {
      expect({for (final k in osymKitapciklari) k.id}, hasLength(osymKitapciklari.length));
      for (final k in osymKitapciklari) {
        expect(k.adres, startsWith('https://dokuman.osym.gov.tr/'));
        expect(k.adres, endsWith('.pdf'));
        for (final b in k.bolumler) {
          expect(osymTuru(k.sinav)!.test(b.test), isNotNull);
        }
      }
    });

    test('sonuç, kayıt ve soru sayısı', () {
      final k = Kitapcik.kayittan(osymKitapciklari.firstWhere((k) => k.id == 'ales-2016-s'));
      k.anahtar[0].setAll(0, [0, 1, 2, null]);
      k.cevap[0].setAll(0, [0, 2, null, 3]);
      k.anahtar[1][0] = 4;
      k.cevap[1][0] = 4;
      final s = k.testSonuclari();
      expect(s.keys, ['sayisal']);
      expect((s['sayisal']!.soru, s['sayisal']!.d, s['sayisal']!.y), (4, 2, 1));
      k.soruSayisi(0, 42);
      final y = Kitapcik.fromMap(jsonDecode(jsonEncode(k.toMap())))!;
      expect(y.toMap(), k.toMap());
      expect(y.cevap[0], hasLength(42));
      expect(y.cevap[0].take(4), [0, 2, null, 3]);
      expect(Kitapcik.fromMap({'id': 'x'}), isNull);
      expect(KitapcikDepo.pdfMi('%PDF-1.4'.codeUnits), isTrue);
      expect(KitapcikDepo.pdfMi('<html>'.codeUnits), isFalse);
    });
  });

  group('Cevap anahtarını okuma', () {
    // Testleri verilen yerlere, sütun başına [satir] soruyla dizer.
    List<OkunanSozcuk> tablo(List<(double, double, int)> testler, int satir,
        {bool bitisik = false, Set<(int, int)> silik = const {}, Set<(int, int)> iptal = const {}}) {
      final l = <OkunanSozcuk>[
        const OkunanSozcuk('2017-ALES', 100, 10, 200, 30),
        const OkunanSozcuk('19-11-2017', 100, 40, 200, 60),
        const OkunanSozcuk('A', 210, 10, 220, 30),
      ];
      for (var t = 0; t < testler.length; t++) {
        final (x, y, n) = testler[t];
        for (var q = 0; q < n; q++) {
          final sx = x + (q ~/ satir) * 90, sy = y + (q % satir) * 24 + (q % 3);
          final h = 'ABCDE'[(q * 3 + t) % 5];
          final sol = q < 9 ? sx + 9 : sx;
          if (bitisik) {
            l.add(OkunanSozcuk('${q + 1}.$h', sol, sy, sx + 45, sy + 16));
            continue;
          }
          l.add(OkunanSozcuk('${q + 1}.', sol, sy, sx + 24, sy + 16));
          if (silik.contains((t, q))) continue;
          l.add(iptal.contains((t, q))
              ? OkunanSozcuk('İptal', sx + 32, sy, sx + 62, sy + 16)
              : OkunanSozcuk(h, sx + 32, sy, sx + 44, sy + 16));
        }
      }
      return l..shuffle();
    }

    void dene(List<(double, double, int)> testler, int satir, {bool bitisik = false}) {
      final r = anahtarCoz(tablo(testler, satir, bitisik: bitisik), testler.length);
      expect(r, hasLength(testler.length));
      for (var t = 0; t < testler.length; t++) {
        expect(r[t].harfler, {
          for (var q = 0; q < testler[t].$3; q++) q: (q * 3 + t) % 5,
        });
      }
    }

    test('yan yana, alt alta ve ikişerli testler', () {
      dene([(50, 100, 50), (350, 100, 50)], 25);
      dene([(50, 100, 50), (50, 500, 50)], 10);
      dene([(50, 100, 40), (300, 100, 40), (50, 800, 40), (300, 800, 40)], 25);
      dene([(50, 100, 60), (400, 100, 60)], 30, bitisik: true);
      dene([(50, 100, 50)], 25);
    });

    test('okunamayan boş kalır, iptal ayrılır, ilk soru eksikse yine bulur', () {
      final r = anahtarCoz(
          tablo([(50, 100, 50), (350, 100, 50)], 25,
              silik: {(0, 7), (1, 0), (0, 0)}, iptal: {(1, 23)}),
          2);
      expect(r, hasLength(2));
      expect(r[0].harfler.containsKey(7), isFalse);
      expect(r[0].harfler, hasLength(48));
      expect(r[1].iptaller, {23});
      expect(r[1].harfler, hasLength(48));
      expect(r[1].harfler[30], (30 * 3 + 1) % 5);
    });

    test('anahtar olmayan sayfa', () {
      expect(anahtarCoz(const [OkunanSozcuk('12.', 0, 0, 20, 16)], 2), isEmpty);
    });
  });
}
