# -*- coding: utf-8 -*-
"""assets/sinav_kitaplari.json: ALES, KPSS, Adalet (AÖF) ve bitki koruma
bayilik sınavı için piyasadaki kitaplar (yayınevi ve kitapçı listelerinden)."""
import json
import os
KOK = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
PG, YR, YD, BH = "Pegem Akademi", "Yargı Yayınevi", "Yediiklim", "Benim Hocam"
K = "Genel / Karma"
A = [
 ("konu", "2027 ALES Konu Anlatımlı", K, PG), ("konu", "2027 ALES VIP Konu Anlatımlı Modüler Set", K, YR),
 ("soru", "2027 ALES Tamamı Çözümlü Soru Bankası", K, PG), ("soru", "2027 ALES VIP Sayısal-Sözel Yetenek Tamamı Çözümlü Soru Bankası", K, YR),
 ("soru", "2027 ALES MASTER Soru Bankası Çözümlü", K, YD),
 ("soru", "2027 ALES Matematik Tamamı Çözümlü Soru Bankası", "Matematik", BH),
 ("soru", "2027 ALES Sayısal Yetenek Tamamı Video Çözümlü Soru Bankası (Deniz Atalay)", "Matematik", YR),
 ("soru", "2027 ALES MASTER Sayısal Yetenek Soru Bankası Çözümlü", "Matematik", YD),
 ("soru", "2027 ALES Türkçe Sözel Yetenek Sözel Mantık Soru Bankası", "Türkçe", BH),
 ("soru", "2027 ALES Sözel Yetenek Tamamı Video Çözümlü Soru Bankası (İbrahim İşbilir)", "Türkçe", YR),
 ("soru", "2027 ALES Sözel Yetenek Türkçe Tamamı Çözümlü Soru Bankası", "Türkçe", PG),
 ("cikmis", "2027 ALES Sayısal Yetenek Matematik Tamamı Çözümlü Çıkmış Sorular", "Matematik", PG),
 ("cikmis", "2027 ALES Sözel Yetenek Türkçe Tamamı Çözümlü Çıkmış Sorular", "Türkçe", PG),
 ("cikmis", "2027 ALES VIP Çıkmış Sorular Son 11 Sınav Çözümlü", K, YR),
 ("deneme", "2027 ALES Tamamı Çözümlü 10 Deneme", K, PG), ("deneme", "ALES 7 Deneme Fasikül Çözümlü", K, "Data Yayınları"),
]
P = [
 ("konu", "2027 KPSS Genel Yetenek Genel Kültür Konu Anlatımlı Tek Kitap", K, PG),
 ("konu", "2027 KPSS Genel Yetenek Genel Kültür Konu Anlatımlı Modüler Set", K, PG),
 ("konu", "2027 KPSS Genel Yetenek Genel Kültür Konu Anlatımı Seti", K, YR),
 ("konu", "2027 KPSS GY-GK Konu Anlatımlı 5'li Set", K, "Data Yayınları"),
 ("konu", "Ben Matematikte Sıfırım Konu Anlatımlı Soru Bankası", "Matematik", YR),
 ("konu", "7 Adımda Problemler ve Sayısal Mantık Konu Anlatımlı Soru Bankası", "Matematik", YD),
 ("konu", "7 Adımda Geometri Konu Anlatımlı Soru Bankası", "Geometri", YD),
 ("konu", "7 Adımda Sözel Mantık Konu Anlatımlı Soru Bankası", "Türkçe", YD),
 ("konu", "Tarihin Pusulası Video Ders Notları", "Tarih", "CBA"),
 ("soru", "2027 KPSS Genel Yetenek Genel Kültür Ezberbozan 3000 Soru Bankası", K, PG),
 ("soru", "2027 KPSS Genel Yetenek Genel Kültür Efsane 5000 Soru Bankası", K, PG),
 ("soru", "2027 KPSS Genel Yetenek Genel Kültür Soru Bankası Seti", K, YR),
 ("soru", "2027 KPSS Türkçe Ezberbozan Soru Bankası", "Türkçe", PG), ("soru", "2027 KPSS Türkçe Soru Dünyası", "Türkçe", YD),
 ("soru", "2027 KPSS Matematik Soru Bankası (İlyas Güneş)", "Matematik", YR), ("soru", "2027 KPSS Matematik Ezberbozan Soru Bankası", "Matematik", PG),
 ("soru", "2027 KPSS Tarih Kayı Soru Bankası Çözümlü (Cengiz Badur)", "Tarih", YD), ("soru", "2027 KPSS Tarih Ezberbozan Soru Bankası", "Tarih", PG),
 ("soru", "2027 KPSS Tarih İlelebet Soru Bankası", "Tarih", "Yönerge"),
 ("soru", "2027 KPSS Coğrafya Ezberbozan Soru Bankası", "Coğrafya", PG), ("soru", "2027 KPSS Coğrafya Pusulası Soru Bankası", "Coğrafya", "CBA"),
 ("soru", "Haritalarla Atak Coğrafya Soru Bankası (Mehmet Eğit)", "Coğrafya", "Eğit Akademi"),
 ("soru", "2027 KPSS Vatandaşlık Ezberbozan Soru Bankası", "Vatandaşlık", PG), ("soru", "2027 KPSS Vatandaşlık Soru Dünyası", "Vatandaşlık", YD),
 ("cikmis", "2027 KPSS GY-GK Çıkmış Sorular 2017-2026 Konularına Göre 2'li Set", K, YR),
 ("cikmis", "2027 KPSS Lisans Çıkmış Sorular Son 9 Yıl Tıpkı Basım", K, "Marka Yayınları"),
 ("deneme", "2027 KPSS Genel Yetenek Genel Kültür 5 Deneme", K, PG), ("deneme", "2027 KPSS Genel Yetenek Genel Kültür 10 Deneme", K, PG),
 ("deneme", "2027 KPSS Türkçe 22 Deneme (Yelda Ünal)", "Türkçe", YR), ("deneme", "2027 KPSS Matematik 20 Deneme (Deniz Atalay)", "Matematik", YR),
 ("deneme", "2027 KPSS Tarih 22 Deneme (Günay Göktaş)", "Tarih", YR), ("deneme", "2027 KPSS Coğrafya 33 Deneme (Engin Eraydın)", "Coğrafya", YR),
 ("deneme", "2027 KPSS Vatandaşlık 44 Deneme (Özgür Özkınık)", "Vatandaşlık", YR),
]
PA = [
 ("konu", "2027 KPSS A Grubu Tüm Kurum Sınavları İçin Kamu Hukuku Konu Anlatımı", "Hukuk (KPSS A)", YR),
 ("konu", "2027 KPSS A Grubu Tüm Kurum Sınavları İçin Özel Hukuk Konu Anlatımı", "Hukuk (KPSS A)", YR),
 ("konu", "2027 KPSS A Grubu Economicus Makro İktisat ve Para Banka Kredi Konu Anlatımlı", "İktisat (KPSS A)", PG),
 ("konu", "2027 KPSS A Grubu Optimus Maliye Konu Anlatımlı", "Maliye (KPSS A)", PG), ("konu", "2027 Üstad-ı Maliye Konu Anlatımı", "Maliye (KPSS A)", "Savaş Yayınevi"),
 ("konu", "2027 KPSS A Grubu Reditus Muhasebe Konu Anlatımlı", "Muhasebe (KPSS A)", PG),
 ("soru", "2027 KPSS A Grubu 5000 Soru Bankası", K, PG),
 ("soru", "2027 KPSS A Grubu Tüm Kurum Sınavları İçin Hukuk Soru Bankası", "Hukuk (KPSS A)", YR),
 ("soru", "2027 KPSS A Grubu Tüm Kurum Sınavları İçin İktisat Soru Bankası", "İktisat (KPSS A)", YR),
 ("soru", "2027 KPSS A Grubu Tüm Kurum Sınavları İçin Maliye Soru Bankası", "Maliye (KPSS A)", YR),
 ("soru", "2027 KPSS A Grubu Tüm Kurum Sınavları İçin Muhasebe Tamamı Çözümlü Soru Bankası", "Muhasebe (KPSS A)", YR),
 ("cikmis", "2027 KPSS A Grubu Hukuk-İktisat-Maliye-Muhasebe 2017-2026 Tamamı Çözümlü Çıkmış Sorular", K, YR),
]
AU = "Anadolu Üniversitesi (AÖF ders kitabı)"
D = [("konu", "Anayasa Hukuku (HUK209U)", "Anayasa Hukuku (AÖF)", AU), ("konu", "Ceza Hukuku Bilgisi (HUK229U)", "Ceza Hukuku Bilgisi (AÖF)", AU),
     ("konu", "Atatürk İlkeleri ve İnkılap Tarihi I (TAR201U)", "Atatürk İlkeleri ve İnkılap Tarihi I (AÖF)", AU), ("konu", "Türk Dili I (TÜR201U)", "Türk Dili I (AÖF)", AU)]
B = [("konu", "Bitki Koruma Ürünleri Bayilik Sınav Kitabı", K, "Akademisyen Kitabevi", "9786253751395"),
     ("konu", "2027 BKUBTS Çalışma Kitabı (2 cilt)", K, "Baykorama"),
     ("soru", "2026 BKUBTS Bitki Koruma Ürünleri Bayilik ve Toptancılık Sınavı Soru Bankası Çözümlü", K, "Data Yayınları")]
out = [{"kaynak": k, "sinif": 0, "tur": x[0], "title": x[1], "subject": x[2], "publisher": x[3],
        "isbn": x[4] if len(x) > 4 else "", "totalPages": 0, "secmeli": False}
       for k, l in (("ALES", A), ("KPSS", P), ("KPSS A", PA), ("Adalet", D), ("Zirai ilaç", B)) for x in l]
assert len({(o["kaynak"], o["title"], o["publisher"]) for o in out}) == len(out)
json.dump(out, open(os.path.join(KOK, "assets/sinav_kitaplari.json"), "w", encoding="utf-8"), ensure_ascii=False, indent=1)
print(len(out), "kitap")
