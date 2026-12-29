/// Kullanıcının kendi eklediği sınavlar (hazır listede olmayan mesleki
/// sınavlar vb.): ad, tarih, dersler ve konular. Öğrenci belgesindeki
/// `ozelSinavlar` alanında saklanır.
class OzelDers {
  const OzelDers(this.ad, this.konular);
  final String ad;
  final List<String> konular;

  Map<String, Object?> toMap() => {'ad': ad, 'konular': konular};
}

class OzelSinav {
  const OzelSinav({
    required this.ad,
    this.tarih,
    this.planda = true,
    this.aciklama = '',
    required this.dersler,
  });

  final String ad;

  /// Sınav günü; açıklanmadıysa null.
  final DateTime? tarih;

  /// Dersleri haftalık plana girsin mi?
  final bool planda;
  final String aciklama;
  final List<OzelDers> dersler;

  Map<String, Object?> toMap() => {
        'ad': ad,
        'tarih': tarih == null ? '' : tarih!.toIso8601String().substring(0, 10),
        'planda': planda,
        'aciklama': aciklama,
        'dersler': [for (final d in dersler) d.toMap()],
      };

  static OzelSinav? fromMap(Object? m) {
    if (m is! Map) return null;
    final ad = (m['ad'] ?? '').toString().trim();
    if (ad.isEmpty) return null;
    final l = m['dersler'];
    return OzelSinav(
      ad: ad,
      tarih: DateTime.tryParse((m['tarih'] ?? '').toString()),
      planda: m['planda'] == true,
      aciklama: (m['aciklama'] ?? '').toString(),
      dersler: [
        if (l is List)
          for (final d in l)
            if (d is Map && (d['ad'] ?? '').toString().trim().isNotEmpty)
              OzelDers((d['ad']).toString().trim(), [
                if (d['konular'] is List)
                  for (final k in d['konular'] as List)
                    if (k.toString().trim().isNotEmpty) k.toString().trim(),
              ]),
      ],
    );
  }

  static List<OzelSinav> listeden(Object? l) => [
        if (l is List)
          for (final m in l)
            if (fromMap(m) case final s?) s,
      ];

  /// [gun] tarihinden sınava kalan gün (tarih yoksa null).
  int? kalanGun(DateTime gun) => tarih == null
      ? null
      : DateTime.utc(tarih!.year, tarih!.month, tarih!.day)
          .difference(DateTime.utc(gun.year, gun.month, gun.day))
          .inDays;

  /// Haftalık plandaki ağırlık: sınav yaklaştıkça artar, sınavdan sonra 0.
  double agirlik(DateTime gun) {
    if (!planda) return 0;
    final k = kalanGun(gun);
    if (k == null) return 0.4;
    if (k < 0) return 0;
    if (k <= 30) return 1.0;
    if (k <= 60) return 0.7;
    if (k <= 120) return 0.4;
    return 0.2;
  }
}

/// Sınav ekle ekranındaki hazır şablonlar. Tarihi açıklanmayanlar boş
/// gelir; hiçbiri kullanıcı açana kadar plana girmez.
final ozelSinavSablonlari = <OzelSinav>[
  OzelSinav(
    ad: 'Bitki Koruma Ürünleri Bayi ve Toptancılık Sınavı (BKUBTS)',
    tarih: DateTime(2027, 10, 17),
    planda: false,
    aciklama: 'Başvuru 1-9 Eylül 2027, geç başvuru 16 Eylül. 50 soru, 75 dakika, geçme puanı 70. Yanlış doğruyu götürmez. '
        'Soru dağılımı 2026 kılavuzuna göredir.',
    dersler: const [
      OzelDers('Mevzuat (Bitki Koruma)', [
        'Ruhsatlandırma ve Piyasaya Arz Yönetmeliği',
        'Toptan ve Perakende Satış ile Depolama Yönetmeliği',
        'Bitki Koruma Ürünleri Kontrol Yönetmeliği',
        'Uygulama ve Denetim Yönetmeliği',
        'Zirai Mücadele Alet ve Makineleri Yönetmeliği',
      ]),
      OzelDers('Hastalık, Zararlı ve Yabancı Otlar', [
        'Fitopatoloji', 'Entomoloji', 'Herboloji', 'Nematoloji', 'Bitki hastalıkları',
        'Bitki zararlıları', 'Yabancı otlar', 'Mücadele yöntemleri',
      ]),
      OzelDers('İlaç, Çevre ve Sağlık', [
        'Çevre ve insan sağlığına etkiler, korunma',
        'Uygulamaya hazırlama, formülasyon ve karışabilirlik',
        'Kalıntı sebepleri ve önlenmesi', 'Direnç ve yönetimi',
        'Toksikoloji ve ekotoksikoloji',
        'Entegre zararlı ve ürün yönetimi, organik tarım',
        'Zirai mücadele teknik talimatları', 'Karekod, kayıt ve izleme',
      ]),
    ],
  ),
  OzelSinav(
    ad: 'Tarımsal Yayım ve Danışmanlık Sınavı',
    planda: false,
    aciklama: '100 soru, geçme puanı 70. Konular önceki sınav duyurularına göredir; '
        'yeni duyuru çıkınca kontrol edin.',
    dersler: const [
      OzelDers('İletişim ve Kişisel Gelişim', [
        'Beden dili', 'İletişim teknikleri', 'Motivasyon teknikleri', 'Sunuş teknikleri',
        'Gruplarla çalışma teknikleri',
      ]),
      OzelDers('Yayım ve Danışmanlık Metotları', [
        'Bireysel yayım metotları', 'Grup yayım metotları', 'Kitle yayım metotları',
        'Amaç ve metot seçimi', 'Dünya ve AB\'de tarımsal danışmanlık',
        'Mevcut durum analizi', 'Proje yönetimi', 'İzleme ve değerlendirme',
        'Kırsal sosyoloji',
      ]),
      OzelDers('Tarımsal Danışmanlık Mevzuatı', [
        'Tarımsal Yayım ve Danışmanlık Yönetmeliği', 'Sınav ve uygulama esasları',
      ]),
    ],
  ),
  OzelSinav(
    ad: 'Tarım Sigortaları Havuzu (TARSİM) Eksperlik Ön Eleme Sınavı',
    planda: false,
    aciklama: 'SEGEM yapar. Konular resmî kılavuzdan değil, genel hazırlık '
        'başlıklarıdır; kılavuz çıkınca düzeltin.',
    dersler: const [
      OzelDers('Tarım Sigortaları Mevzuatı', [
        '5363 sayılı Tarım Sigortaları Kanunu', 'Tarım Sigortaları Havuzu ve işleyişi',
        'Genel şartlar', 'Eksperin görev ve sorumlulukları',
      ]),
      OzelDers('Sigortacılık Bilgisi', [
        'Risk ve sigorta kavramları', 'Sigorta sözleşmesi', 'Prim, muafiyet ve tazminat',
      ]),
      OzelDers('Bitkisel Ürün Hasar Tespiti', [
        'Dolu hasarı', 'Don hasarı', 'Fırtına ve sel hasarı', 'Verim ve kalite kaybı tespiti',
        'Sera sigortası', 'Kuraklık verim sigortası',
      ]),
    ],
  ),
  OzelSinav(
    ad: 'TİGEM Ziraat Mühendisi Alım Sınavı',
    planda: false,
    aciklama: 'Yazılı ve sözlü yapılır. Konular 2020 ve 2025 ilanlarına göredir; '
        'yeni ilan çıkınca kontrol edin.',
    dersler: const [
      OzelDers('Kurum Bilgisi ve Mevzuat (TİGEM)', [
        'TİGEM Ana Statüsü', 'TİGEM organizasyon yapısı', '399 sayılı KHK', 'İnkılap tarihi',
      ]),
      _ziraatAlan,
    ],
  ),
  OzelSinav(
    ad: 'Ziraat Mühendisi İşe Alım Sınavı (TMO, Tarım Kredi, Türkşeker, Bakanlık)',
    planda: false,
    aciklama: 'Genel hazırlık şablonudur. Konular ve şartlar kurumun ilanına göre '
        'değişir; ilan çıkınca adını, tarihini ve konularını düzeltin.',
    dersler: const [
      _ziraatAlan,
      OzelDers('Kurum ve Memuriyet Mevzuatı', [
        '657 sayılı Devlet Memurları Kanunu', 'Kurumun yapısı ve görevleri',
        '5488 sayılı Tarım Kanunu', 'Toprak koruma ve arazi kullanımı mevzuatı',
      ]),
    ],
  ),
];

/// Ziraat mühendisi alım sınavlarının ortak alan dersi; iki şablonda da aynı
/// ders olduğu için çalışma kayıtları ortak kalır.
const _ziraatAlan = OzelDers('Ziraat Alan Bilgisi', [
  'Botanik ve ekoloji', 'Toprak bilimi', 'Bitki besleme ve gübreleme', 'Tarla bitkileri',
  'Bahçe bitkileri', 'Bitki koruma', 'Hayvansal üretim', 'Tarımsal mekanizasyon',
  'Tarımsal yapılar ve sulama', 'Tarım ekonomisi',
]);
