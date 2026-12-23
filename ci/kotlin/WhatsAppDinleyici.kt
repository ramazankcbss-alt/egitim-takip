package PAKET

import android.app.Notification
import android.app.Person
import android.content.Context
import android.os.Build
import android.os.Bundle
import android.service.notification.NotificationListenerService
import android.service.notification.StatusBarNotification
import org.json.JSONArray
import org.json.JSONObject
import java.text.Normalizer
import java.util.Locale

/**
 * Koçun WhatsApp mesajlarını bildirimden yakalar.
 * Yalnızca kullanıcının seçtiği kişiden gelen ve koçluk mesajına benzeyen
 * bildirimleri telefonda kuyruğa yazar; diğer bildirimlere dokunmaz.
 */
class WhatsAppDinleyici : NotificationListenerService() {

    override fun onListenerConnected() {
        super.onListenerConnected()
        try {
            activeNotifications?.forEach { isle(it) }
        } catch (_: Exception) {
        }
    }

    override fun onNotificationPosted(sbn: StatusBarNotification?) {
        try {
            if (sbn != null) isle(sbn)
        } catch (_: Exception) {
        }
    }

    private fun isle(sbn: StatusBarNotification) {
        if (sbn.packageName != "com.whatsapp" && sbn.packageName != "com.whatsapp.w4b") return
        val aranan = KocKuyrugu.gonderen(this)
        if (aranan.isBlank()) return
        val ek = sbn.notification?.extras ?: return
        val baslik = ek.getCharSequence(Notification.EXTRA_TITLE)?.toString() ?: ""
        val baslikUyar = KocKuyrugu.kisiUyar(baslik, aranan)
        var bulundu = false
        @Suppress("DEPRECATION")
        val mesajlar = ek.getParcelableArray(Notification.EXTRA_MESSAGES)
        mesajlar?.forEach { p ->
            val b = p as? Bundle ?: return@forEach
            val metin = b.getCharSequence("text")?.toString() ?: return@forEach
            if (baslikUyar || KocKuyrugu.kisiUyar(kisi(b), aranan)) {
                bulundu = true
                KocKuyrugu.ekle(this, metin, b.getLong("time", sbn.postTime))
            }
        }
        if (!bulundu && baslikUyar) {
            val metin = (ek.getCharSequence(Notification.EXTRA_BIG_TEXT)
                ?: ek.getCharSequence(Notification.EXTRA_TEXT))?.toString() ?: return
            KocKuyrugu.ekle(this, metin, sbn.postTime)
        }
    }

    private fun kisi(b: Bundle): String {
        val ad = b.getCharSequence("sender")?.toString()
        if (!ad.isNullOrBlank()) return ad
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            @Suppress("DEPRECATION")
            return b.getParcelable<Person>("sender_person")?.name?.toString() ?: ""
        }
        return ""
    }
}

/** Yakalanan mesajların telefondaki kuyruğu (uygulama açılınca işlenir). */
object KocKuyrugu {
    private const val DOSYA = "egitim_takip_koc"
    private val anahtarlar = listOf("analiz", "katilma", "odev", "kocluk")

    private fun depo(c: Context) = c.getSharedPreferences(DOSYA, Context.MODE_PRIVATE)

    fun sade(s: String): String =
        Normalizer.normalize(s.lowercase(Locale("tr")), Normalizer.Form.NFD)
            .replace(Regex("\\p{Mn}+"), "").replace('ı', 'i')

    fun kisiUyar(ad: String, aranan: String): Boolean {
        val a = sade(ad)
        val kelimeler = sade(aranan).split(Regex("[^a-z0-9]+")).filter { it.isNotEmpty() }
        return kelimeler.isNotEmpty() && kelimeler.all { a.contains(it) }
    }

    fun gonderen(c: Context): String = depo(c).getString("gonderen", "") ?: ""
    fun ogrenci(c: Context): String = depo(c).getString("ogrenci", "") ?: ""

    fun ayarla(c: Context, gonderen: String, ogrenci: String) {
        depo(c).edit().putString("gonderen", gonderen).putString("ogrenci", ogrenci).apply()
    }

    @Synchronized
    fun ekle(c: Context, metin: String, zaman: Long) {
        val s = sade(metin)
        if (anahtarlar.none { s.contains(it) }) return
        val dizi = JSONArray(depo(c).getString("kuyruk", "[]"))
        val id = metin.hashCode().toString() + "-" + zaman
        for (i in 0 until dizi.length()) if (dizi.getJSONObject(i).getString("id") == id) return
        dizi.put(JSONObject().put("id", id).put("metin", metin).put("tarih", zaman))
        while (dizi.length() > 60) dizi.remove(0)
        depo(c).edit().putString("kuyruk", dizi.toString()).apply()
    }

    @Synchronized
    fun al(c: Context): List<Map<String, Any>> {
        val dizi = JSONArray(depo(c).getString("kuyruk", "[]"))
        return (0 until dizi.length()).map {
            val o = dizi.getJSONObject(it)
            mapOf("id" to o.getString("id"), "metin" to o.getString("metin"), "tarih" to o.getLong("tarih"))
        }
    }

    @Synchronized
    fun sil(c: Context, idler: List<String>) {
        val eski = JSONArray(depo(c).getString("kuyruk", "[]"))
        val yeni = JSONArray()
        for (i in 0 until eski.length()) {
            val o = eski.getJSONObject(i)
            if (o.getString("id") !in idler) yeni.put(o)
        }
        depo(c).edit().putString("kuyruk", yeni.toString()).apply()
    }
}
