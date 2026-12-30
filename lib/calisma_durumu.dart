/// Uygulamadan çalışan kullanıcının ilerlemesi: bitirilen anlatımlar, konu
/// testlerinin son sonucu ve tekrar çözülecek yanlış sorular.
class CalismaDurumu {
  const CalismaDurumu({
    this.okunan = const {},
    this.testler = const {},
    this.yanlislar = const {},
  });

  final Set<String> okunan; // anlatım kimlikleri
  final Map<String, (int, int)> testler; // anlatım -> (doğru, soru)
  final Set<String> yanlislar; // soru kimlikleri

  factory CalismaDurumu.fromMap(Map<String, dynamic>? m) {
    Set<String> kume(Object? l) => l is List ? {for (final x in l) x.toString()} : {};
    final t = m?['testler'];
    return CalismaDurumu(
      okunan: kume(m?['okunan']),
      yanlislar: kume(m?['yanlislar']),
      testler: {
        if (t is Map)
          for (final e in t.entries)
            if (e.value case [final num d, final num n]) '${e.key}': (d.toInt(), n.toInt()),
      },
    );
  }

  Map<String, dynamic> toMap() => {
        'okunan': okunan.toList(),
        'testler': {for (final e in testler.entries) e.key: [e.value.$1, e.value.$2]},
        'yanlislar': yanlislar.toList(),
      };

  CalismaDurumu okundu(String anlatim, {bool evet = true}) => CalismaDurumu(
        okunan: evet ? {...okunan, anlatim} : ({...okunan}..remove(anlatim)),
        testler: testler,
        yanlislar: yanlislar,
      );

  /// Çözülen sorular: yanlış ve boşlar tekrar listesine girer, doğrular çıkar.
  CalismaDurumu cozuldu(Map<String, bool> sonuc, {String? anlatim}) {
    final d = sonuc.values.where((x) => x).length;
    return CalismaDurumu(
      okunan: okunan,
      testler: {...testler, if (anlatim != null) anlatim: (d, sonuc.length)},
      yanlislar: {
        ...yanlislar.where((y) => sonuc[y] != true),
        for (final e in sonuc.entries)
          if (!e.value) e.key,
      },
    );
  }
}
