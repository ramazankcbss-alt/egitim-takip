package PAKET

import android.Manifest
import android.content.ComponentName
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.provider.Settings
import android.view.WindowManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.util.zip.ZipInputStream

/**
 * SMS kutusundan kurum deneme sonuçlarını okumak için kanal.
 * Yalnızca okuma yapar; SMS göndermez, silmez.
 */
class MainActivity : FlutterActivity() {
    private var bekleyen: MethodChannel.Result? = null
    private val izinKodu = 4242
    private var paylasilan: String? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        paylasimiOku(intent)
        kocKanali(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "egitim_takip/sms")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "izinVar" -> result.success(izinVar())
                    "izinIste" -> {
                        if (izinVar()) {
                            result.success(true)
                        } else {
                            bekleyen?.success(false)
                            bekleyen = result
                            requestPermissions(arrayOf(Manifest.permission.READ_SMS), izinKodu)
                        }
                    }
                    "oku" -> {
                        if (!izinVar()) {
                            result.success(emptyList<Map<String, Any>>())
                        } else {
                            try {
                                val gonderen = call.argument<String>("gonderen") ?: ""
                                val ifade = call.argument<String>("ifade") ?: ""
                                val sonra = (call.argument<Number>("sonra") ?: 0).toLong()
                                result.success(oku(gonderen, ifade, sonra))
                            } catch (e: Exception) {
                                result.error("SMS", e.message, null)
                            }
                        }
                    }
                    else -> result.notImplemented()
                }
            }
    }

    /** Koçun WhatsApp mesajları ve paylaşılan sohbet metni. */
    private fun kocKanali(motor: FlutterEngine) {
        MethodChannel(motor.dartExecutor.binaryMessenger, "egitim_takip/koc")
            .setMethodCallHandler { call, result ->
                try {
                    when (call.method) {
                        "izinVar" -> {
                            val l = Settings.Secure.getString(contentResolver, "enabled_notification_listeners") ?: ""
                            val ad = ComponentName(this, WhatsAppDinleyici::class.java)
                            result.success(l.split(":").any { ComponentName.unflattenFromString(it) == ad })
                        }
                        "izinAc" -> {
                            startActivity(Intent(Settings.ACTION_NOTIFICATION_LISTENER_SETTINGS))
                            result.success(true)
                        }
                        "uygulamaBilgisi" -> {
                            startActivity(Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS,
                                Uri.fromParts("package", packageName, null)))
                            result.success(true)
                        }
                        "ayar" -> result.success(mapOf(
                            "gonderen" to KocKuyrugu.gonderen(this), "grup" to KocKuyrugu.grup(this),
                            "ogrenci" to KocKuyrugu.ogrenci(this)))
                        "ayarla" -> {
                            KocKuyrugu.ayarla(this, call.argument<String>("gonderen") ?: "",
                                call.argument<String>("grup") ?: "",
                                call.argument<String>("ogrenci") ?: "")
                            result.success(true)
                        }
                        "al" -> result.success(KocKuyrugu.al(this))
                        "sil" -> {
                            KocKuyrugu.sil(this, call.argument<List<String>>("idler") ?: emptyList())
                            result.success(true)
                        }
                        "paylasilan" -> {
                            result.success(paylasilan)
                            paylasilan = null
                        }
                        "ekranAcik" -> {
                            if (call.argument<Boolean>("acik") == true)
                                window.addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
                            else window.clearFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
                            result.success(true)
                        }
                        else -> result.notImplemented()
                    }
                } catch (e: Exception) {
                    result.error("KOC", e.message, null)
                }
            }
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        paylasimiOku(intent)
    }

    /** WhatsApp "Sohbeti dışa aktar" dosyası (.txt / .zip) ya da paylaşılan metin. */
    private fun paylasimiOku(i: Intent?) {
        if (i == null || (i.action != Intent.ACTION_SEND && i.action != Intent.ACTION_SEND_MULTIPLE)) return
        try {
            val adresler = mutableListOf<Uri>()
            if (i.action == Intent.ACTION_SEND_MULTIPLE) {
                @Suppress("DEPRECATION")
                i.getParcelableArrayListExtra<Uri>(Intent.EXTRA_STREAM)?.let { adresler.addAll(it) }
            } else {
                @Suppress("DEPRECATION")
                i.getParcelableExtra<Uri>(Intent.EXTRA_STREAM)?.let { adresler.add(it) }
            }
            for (u in adresler) {
                val m = dosyaMetni(u)
                if (!m.isNullOrBlank()) {
                    paylasilan = m
                    break
                }
            }
            if (paylasilan == null) paylasilan = i.getCharSequenceExtra(Intent.EXTRA_TEXT)?.toString()
        } catch (_: Exception) {
        }
        i.action = Intent.ACTION_MAIN // ekran yeniden kurulursa tekrar işlenmesin
    }

    private fun dosyaMetni(u: Uri): String? {
        val sinir = 5 * 1024 * 1024
        val veri = contentResolver.openInputStream(u)?.use { g ->
            val b = java.io.BufferedInputStream(g)
            b.mark(4)
            val zip = b.read() == 'P'.code && b.read() == 'K'.code
            b.reset()
            if (zip) {
                val z = ZipInputStream(b)
                var oge = z.nextEntry
                while (oge != null && !oge.name.endsWith(".txt", true)) oge = z.nextEntry
                if (oge == null) null else sinirliOku(z, sinir)
            } else sinirliOku(b, sinir)
        } ?: return null
        if (veri.any { it == 0.toByte() }) return null // resim, video vb.
        return String(veri, Charsets.UTF_8)
    }

    private fun sinirliOku(g: java.io.InputStream, sinir: Int): ByteArray? {
        val c = java.io.ByteArrayOutputStream()
        val t = ByteArray(16384)
        while (true) {
            val n = g.read(t)
            if (n < 0) return c.toByteArray()
            c.write(t, 0, n)
            if (c.size() > sinir) return null
        }
    }

    private fun izinVar(): Boolean =
        checkSelfPermission(Manifest.permission.READ_SMS) == PackageManager.PERMISSION_GRANTED

    private fun oku(gonderen: String, ifade: String, sonra: Long): List<Map<String, Any>> {
        val liste = mutableListOf<Map<String, Any>>()
        val secim = "date > ? AND (UPPER(address) LIKE ? OR body LIKE ?)"
        val argumanlar = arrayOf(
            sonra.toString(),
            "%" + gonderen.uppercase() + "%",
            "%" + ifade + "%"
        )
        contentResolver.query(
            Uri.parse("content://sms/inbox"),
            arrayOf("_id", "address", "body", "date"),
            secim, argumanlar, "date DESC"
        )?.use { c ->
            val iId = c.getColumnIndexOrThrow("_id")
            val iAdres = c.getColumnIndexOrThrow("address")
            val iMetin = c.getColumnIndexOrThrow("body")
            val iTarih = c.getColumnIndexOrThrow("date")
            while (c.moveToNext() && liste.size < 300) {
                liste.add(
                    mapOf(
                        "id" to c.getLong(iId).toString(),
                        "adres" to (c.getString(iAdres) ?: ""),
                        "metin" to (c.getString(iMetin) ?: ""),
                        "tarih" to c.getLong(iTarih)
                    )
                )
            }
        }
        return liste
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode == izinKodu) {
            bekleyen?.success(
                grantResults.isNotEmpty() && grantResults[0] == PackageManager.PERMISSION_GRANTED
            )
            bekleyen = null
        }
    }
}
