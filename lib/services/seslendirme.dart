import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';

const _sira = [
  'birinci', 'ikinci', 'üçüncü', 'dördüncü', 'beşinci', 'altıncı', 'yedinci', 'sekizinci',
  'dokuzuncu', 'onuncu', 'on birinci', 'on ikinci', 'on üçüncü', 'on dördüncü', 'on beşinci',
  'on altıncı', 'on yedinci', 'on sekizinci', 'on dokuzuncu', 'yirminci',
];
const _romen = [
  'I', 'II', 'III', 'IV', 'V', 'VI', 'VII', 'VIII', 'IX', 'X', 'XI', 'XII', 'XIII', 'XIV', 'XV',
  'XVI', 'XVII', 'XVIII', 'XIX', 'XX',
];
const _ust = {'⁰': '0', '¹': '1', '²': '2', '³': '3', '⁴': '4', '⁵': '5', '⁶': '6', '⁷': '7', '⁸': '8', '⁹': '9', '⁻': '-', '⁺': '+', 'ⁿ': 'n', 'ᵐ': 'm', 'ˣ': 'x'};

/// Yazıyı sesli okunacak hâle getirir: matematik işaretleri ve Romen
/// rakamları sözcüğe çevrilir.
String okunus(String yazi) {
  var s = yazi;
  s = s.replaceAllMapped(RegExp(r'\b([IVX]+)\. '), (m) {
    final i = _romen.indexOf(m[1]!);
    return i < 0 ? m[0]! : '${_sira[i]} ';
  });
  s = s.replaceAllMapped(RegExp('[${_ust.keys.join()}]+'), (m) {
    final u = m[0]!.split('').map((c) => _ust[c]!).join();
    if (u == '2') return ' kare ';
    if (u == '3') return ' küp ';
    return ' üssü ${u.replaceAll('-', 'eksi ').replaceAll('+', ' artı ')} ';
  });
  final matematik = RegExp(r'[=×÷√<>≤≥≡]|\d \+ |x').hasMatch(yazi);
  s = s.replaceAllMapped(RegExp(r'\|([^|]+)\|'), (m) => ' mutlak değer ${m[1]} ');
  s = s.replaceAllMapped(RegExp(r'%\s*(\d)'), (m) => 'yüzde ${m[1]}');
  s = s.replaceAllMapped(RegExp(r'(\d|\)|[a-zπ])\s*/\s*(\d|\(|[a-z])'), (m) => '${m[1]} bölü ${m[2]}');
  const isaret = {
    '×': ' çarpı ', '÷': ' bölü ', '√': ' karekök ', '=': ' eşittir ', '≤': ' küçük eşit ',
    '≥': ' büyük eşit ', '<': ' küçüktür ', '>': ' büyüktür ', '≡': ' denktir ', 'π': ' pi ',
    '∪': ' birleşim ', '∩': ' kesişim ', '∘': ' bileşke ', '★': ' yıldız ', '+': ' artı ',
    '•': ' ', '"': ' ',
  };
  isaret.forEach((k, v) => s = s.replaceAll(k, v));
  if (matematik) {
    s = s.replaceAll(' - ', ' eksi ');
    s = s.replaceAllMapped(RegExp(r'(^|[\s(])-(?=[\da-z(])'), (m) => '${m[1]}eksi ');
  }
  return s.replaceAll(RegExp(r'\s+'), ' ').trim();
}

/// Telefonun metin okuma motoruyla parça parça okur; duraklatınca kaldığı
/// parçadan sürer.
class Seslendirici extends ChangeNotifier {
  final _tts = FlutterTts();
  List<String> _parcalar = const [];
  int _i = 0;
  int _tur = 0; // her başlat / durdur eski döngüyü geçersiz kılar
  bool _hazir = false;
  bool caliyor = false;
  double hiz = 1.0;
  String? hata;

  /// Son parça da okununca çağrılır.
  VoidCallback? bitti;

  int get sira => _i;

  void yukle(List<String> parcalar) {
    durdur();
    _parcalar = parcalar;
    _i = 0;
  }

  Future<bool> _hazirla() async {
    if (_hazir) return true;
    try {
      final var_ = await _tts.isLanguageAvailable('tr-TR');
      if (var_ != true) {
        hata = 'Telefonda Türkçe ses yok. Ayarlar > Metin okuma bölümünden Türkçe ses verisini indir.';
        return false;
      }
      await _tts.setLanguage('tr-TR');
      await _tts.awaitSpeakCompletion(true);
      _hazir = true;
      hata = null;
      return true;
    } catch (e) {
      hata = 'Sesli okuma başlatılamadı: $e';
      return false;
    }
  }

  Future<void> oynat([int? parca]) async {
    final tur = ++_tur;
    if (parca != null) _i = parca;
    if (_i >= _parcalar.length) _i = 0;
    if (!await _hazirla() || tur != _tur) {
      notifyListeners();
      return;
    }
    caliyor = true;
    notifyListeners();
    await _tts.stop();
    await _tts.setSpeechRate(0.5 * hiz);
    while (tur == _tur && _i < _parcalar.length) {
      final m = okunus(_parcalar[_i]);
      if (m.isNotEmpty) {
        final r = await _tts.speak(m);
        if (tur != _tur) return;
        if (r != 1) {
          hata = 'Sesli okuma başlatılamadı.';
          caliyor = false;
          notifyListeners();
          return;
        }
      }
      _i++;
      notifyListeners();
    }
    if (tur != _tur) return;
    caliyor = false;
    notifyListeners();
    bitti?.call();
  }

  Future<void> durdur() async {
    _tur++;
    final calan = caliyor;
    caliyor = false;
    if (calan) {
      notifyListeners();
      await _tts.stop();
    }
  }

  Future<void> hizAyarla(double h) async {
    hiz = h;
    if (caliyor) {
      await oynat(_i);
    } else {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _tur++;
    _tts.stop();
    super.dispose();
  }
}
