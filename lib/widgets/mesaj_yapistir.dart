import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models.dart';
import '../services/koc_notlari.dart';
import 'common.dart';

/// Kopyalanan WhatsApp mesajını ekler. [grup]: sınıf grubu (ödev / kontrol),
/// değilse koçun kendi mesajı.
Future<void> mesajYapistir(BuildContext context, Student o, AppUser me,
    {required bool grup}) async {
  final pano = await Clipboard.getData(Clipboard.kTextPlain);
  if (!context.mounted) return;
  final c = TextEditingController(text: pano?.text ?? '');
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(grup ? 'Grup mesajını ekle' : 'Koçun mesajını ekle'),
      content: SizedBox(
        width: 400,
        child: TextField(
          controller: c,
          minLines: 5,
          maxLines: 10,
          decoration: const InputDecoration(
            hintText: 'WhatsApp\'ta mesaja uzun basıp kopyalayın, buraya yapıştırın.',
            border: OutlineInputBorder(),
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Vazgeç')),
        FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Ekle')),
      ],
    ),
  );
  final metin = c.text;
  WidgetsBinding.instance.addPostFrameCallback((_) => c.dispose());
  if (ok != true || metin.trim().isEmpty || !context.mounted) return;
  var tarih = DateTime.now();
  if (sohbetAyir(metin).isEmpty) {
    final m = grup ? grupMesajiCoz(metin, ad: o.name) : kocMesajiCoz(metin);
    if (m == null || m.tur == 'duyuru') {
      showInfo(
          context,
          grup
              ? 'Bu mesajda ders ödevi ya da ${o.name} için kontrol sonucu yok.'
              : 'Bu metin koçun mesajına benzemiyor. Grup ödevlerini Dersane Ödev bölümünden ekleyin.');
      return;
    }
    final t = await showDatePicker(
      context: context,
      helpText: 'Mesaj hangi gün geldi?',
      initialDate: today(),
      firstDate: today().subtract(const Duration(days: 400)),
      lastDate: today(),
    );
    if (t == null || !context.mounted) return;
    tarih = DateUtils.isSameDay(t, tarih) ? tarih : t.add(const Duration(hours: 12));
  }
  await runSafe(context, () async {
    final (bulunan, eklenen) =
        await KocAktarici.metinEkle(me, o.id, metin, tarih, grup: grup, ad: o.name);
    if (context.mounted) {
      showInfo(
          context,
          bulunan == 0
              ? 'Eklenecek mesaj bulunamadı.'
              : (eklenen == 0 ? 'Bu mesaj zaten ekli.' : '$eklenen kayıt eklendi.'));
    }
  });
}

/// WhatsApp bildirimlerini okuma izni için açıklama ve ayar ekranı.
Future<bool> whatsappIzniIste(BuildContext context, String kimin) async {
  if (await KocAktarici.izinVar()) return true;
  if (!context.mounted) return false;
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      icon: const Icon(Icons.mark_chat_read_outlined, size: 36),
      title: const Text('WhatsApp\'tan otomatik al'),
      content: SingleChildScrollView(
        child: Text('Uygulama, WhatsApp bildirimlerinden yalnızca $kimin mesajlarını alır. '
            'Diğer mesajlarınız kaydedilmez.\n\n'
            'Açılacak listede "Eğitim Takip"i bulup izin verin.\n\n'
            'Düğme soluksa ya da "Kısıtlanmış ayar" uyarısı çıkarsa: buradaki '
            '"Uygulama bilgisi"ne girin, sağ üstteki ⋮ menüsünden '
            '"Kısıtlanmış ayarlara izin ver"i seçin, sonra tekrar deneyin.'),
      ),
      actions: [
        const TextButton(onPressed: KocAktarici.uygulamaBilgisi, child: Text('Uygulama bilgisi')),
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Vazgeç')),
        FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Devam')),
      ],
    ),
  );
  if (ok != true) return false;
  await KocAktarici.izinAc();
  return true;
}
