# -*- coding: utf-8 -*-
"""ALES / KPSS / AÖF Adalet hazırlık içeriğini üretir:
assets/hazirlik_icerik.json. Kullanım: python3 ci/hazirlik/uret.py
Sorular özgündür; ÖSYM ve AÖF soruları kopyalanmaz."""
import json
import os
import random
import sys
import zlib

BURASI = os.path.dirname(os.path.abspath(__file__))
KOK = os.path.dirname(os.path.dirname(BURASI))
sys.path.insert(0, BURASI)
import adalet  # noqa: E402
import adalet2  # noqa: E402
import sayisal  # noqa: E402
import sozel  # noqa: E402
import uretec  # noqa: E402
import uretec2  # noqa: E402

ags = json.load(open(os.path.join(KOK, "assets/ags_icerik.json"), encoding="utf-8"))


def secenek(dogru, digerleri, tohum):
    hepsi = [str(dogru)] + [str(x) for x in digerleri]
    assert len(set(hepsi)) == 5, hepsi
    try:
        s = sorted(hepsi, key=float)
        # Doğru yanıt hep ortada kalmasın: bazılarında en küçük çeldirici
        # yerine en büyükten daha büyük bir sayı konur.
        if s[2] == str(dogru) and all(x.isdigit() for x in s) and random.Random(tohum).random() < 0.5:
            s = s[1:] + [str(2 * int(s[4]) - int(s[3]))]
    except ValueError:
        s = hepsi[:]
        random.Random(tohum).shuffle(s)
    return s, s.index(str(dogru))


dersler, sorular = [], []


def ders(id, sinav, test, ad, konular, takip=""):
    dersler.append({"id": id, "sinav": sinav, "test": test, "ad": ad, "takip": takip,
                    "konular": [{"ad": k, "ozet": o} for k, o in konular]})


def soru(ders, konu, metin, sec, cevap, acik):
    metin = metin.replace("Ay\u015fe", "Emine").replace("Ahmet tek", "Murat tek")
    # Kimlik metinden gelir: araya soru eklenince kayıtlı yanlışlar bozulmaz.
    sorular.append({"id": f"{ders}-{zlib.crc32(metin.encode()):08x}", "ders": ders, "konu": konu, "soru": metin,
                    "secenekler": sec, "cevap": cevap, "aciklama": acik})


def agsden(ags_ders, yeni_ders, harita):
    for s in ags["sorular"]:
        if s["ders"] == ags_ders and s["konu"] in harita:
            sec, i = s["secenekler"], s["cevap"]
            if ags_ders == "cografya":  # AGS bankasında yanıtlar tek şıkta toplanmış
                sec, i = secenek(sec[i], sec[:i] + sec[i + 1:], s["soru"] + "k")
            soru(yeni_ders, harita[s["konu"]], s["soru"], sec, i, s["aciklama"])


# --- ALES ---------------------------------------------------------------
for k, m, d, c, a, hesap in sayisal.S:
    assert hesap == d, (m, d, hesap)
    soru("ales-sayisal", k, m, *secenek(d, c, m), a)
agsden("sayisal", "ales-sayisal", {
    "Temel İşlemler": "Matematik: Temel Kavramlar", "Problemler": "Matematik: Sayı-Kesir Problemleri",
    "Sayısal Mantık": "Matematik: Sayısal Mantık", "Veri Yorumlama": "Matematik: Tablo-Grafik Yorumlama"})


def sozel_sec(x, m):
    return (x[0], x[1]) if isinstance(x, tuple) else secenek(x[0], x[1:], m)


for k, m, x, a in sozel.S:
    soru("ales-sozel", k, m, *sozel_sec(x, m), a)
agsden("sozel", "ales-sozel", {
    "Sözcükte Anlam": "Türkçe: Sözcükte Anlam", "Cümlede Anlam": "Türkçe: Cümlede Anlam",
    "Anlatımın Oluşması": "Türkçe: Anlatım Akışı ve Cümle Sıralama",
    "Paragrafta Anlam": "Türkçe: Paragrafta Ana Düşünce", "Sözel Mantık": "Türkçe: Sözel Mantık"})

# --- KPSS ---------------------------------------------------------------
TR = {"Türkçe: Cümle Tamamlama": "Türkçe: Cümlede Anlam",
      "Türkçe: Anlatım Akışı ve Cümle Sıralama": "Türkçe: Paragraf",
      "Türkçe: Paragrafta Ana Düşünce": "Türkçe: Paragraf",
      "Türkçe: Paragrafta Yardımcı Düşünce": "Türkçe: Paragraf",
      "Türkçe: Uzun Paragraf Soruları": "Türkçe: Paragraf"}
KPSS_DISI = {"Matematik: Fonksiyonlar", "Matematik: Kümeler", "Matematik: Olasılık",
             "Matematik: Permütasyon-Kombinasyon", "Matematik: Veri-İstatistik"}
MAT = {"Matematik: İşlem ve Modüler Aritmetik": "Matematik: Temel Kavramlar",
       "Matematik: Tablo-Grafik Yorumlama": "Matematik: Grafik Problemleri"}
for s in list(sorular):
    if s["ders"] == "ales-sozel":
        soru("kpss-turkce", TR.get(s["konu"], s["konu"]), s["soru"], s["secenekler"], s["cevap"], s["aciklama"])
    elif s["ders"] == "ales-sayisal" and s["konu"] not in KPSS_DISI:
        k = "Matematik: Geometri" if s["konu"].startswith("Geometri: ") else MAT.get(s["konu"], s["konu"])
        soru("kpss-matematik", k, s["soru"], s["secenekler"], s["cevap"], s["aciklama"])
for x in ("tarih", "cografya"):
    agsden(x, f"kpss-{x}", {k["ad"]: k["ad"] for d in ags["dersler"] if d["id"] == x for k in d["konular"]})

# --- AÖF Adalet (KPSS ile ortak konular iki yere de girer) ----------------
for id, d, takip, kpss in [
        ("aof-anayasa", adalet.ANAYASA, "Anayasa Hukuku (AÖF)", "kpss-vatandaslik"),
        ("aof-ceza", adalet.CEZA, "Ceza Hukuku Bilgisi (AÖF)", None),
        ("aof-inkilap", adalet2.INKILAP, "Atatürk İlkeleri ve İnkılap Tarihi I (AÖF)", "kpss-tarih"),
        ("aof-turkdili", adalet2.TURKDILI, "Türk Dili I (AÖF)", "kpss-turkce")]:
    ders(id, "AOF", "", d["ad"], d["konular"], takip)
    for q in d["sorular"]:
        sec, i = secenek(q[2][0], q[2][1:], q[1])
        soru(id, q[0], q[1], sec, i, q[3])
        if kpss and q[4]:
            soru(kpss, q[4], q[1], sec, i, q[3])

# --- Ders anlatımları (ders/*.txt) ve konuya bağlı sorular ------------------
# "@ ders1,ders2 ; Konu" başlıktır (aynı anlatım birkaç derse bağlanabilir),
# "?" ile başlayan satır soru | doğru | dört çeldirici | açıklama.
anlatimlar, konu_anlatim = [], {}


def anlatim_oku():
    for dosya in sorted(os.listdir(os.path.join(BURASI, "ders"))):
        if not dosya.endswith(".txt"):
            continue
        hedefler, govde, sorulari = [], [], []

        def bitir():
            if not hedefler:
                return
            ek = govde[:1] == ["+"]  # var olan anlatıma eklenen ileri bölüm
            if ek:
                no = konu_anlatim[hedefler[0][0]][hedefler[0][1]]
                assert hedefler[0][1] in no, hedefler
                no = hedefler[0][1]
                a = next(a for a in anlatimlar if a["id"] == no)
                a["metin"] += "\n" + "\n".join(govde[1:]).strip()
            elif govde:
                no = hedefler[0][1]  # kalıcı kimlik: konunun adı
                assert no not in [a["id"] for a in anlatimlar], no
                ad = hedefler[0][1].split(": ")[-1]
                anlatimlar.append({"id": no, "ad": ad, "metin": "\n".join(govde).strip()})
                for d, k in hedefler:
                    konu_anlatim.setdefault(d, {}).setdefault(k, []).append(no)
            else:  # yalnız ek soru: konunun var olan anlatımına bağlanır
                no = konu_anlatim[hedefler[0][0]][hedefler[0][1]][0]
            for q in sorulari:
                sira = q.endswith("!sira")
                p = [x.strip() for x in q.replace("!sira", "").split(" | ")]
                assert len(p) == 7, (len(p), q[:80])
                m = p[0].replace("\\n", "\n")
                sec, i = (p[1:6], 0) if sira else secenek(p[1], p[2:6], m)
                if sira:  # yalnız doğru yanıtın yeri değişir
                    i = len(m) % 5
                    sec = p[2:6][:i] + [p[1]] + p[2:6][i:]
                for d, k in hedefler:
                    soru(d, k, m, sec, i, p[6])
                    sorular[-1]["anlatim"] = no
            uretilen = govde and not ek and uretec.URETECLER.get(hedefler[0][1])
            if uretilen:
                kk = hedefler[0][1]
                for m, dogru, diger, acik in uretec.uret(kk) + uretec.uret(
                        kk, uretec2.ADET2.get(kk, 8), uretec2.URETECLER2):
                    sec, i = secenek(dogru, diger, m)
                    for d, k in hedefler:
                        soru(d, k, m, sec, i, acik)
                        sorular[-1]["anlatim"] = no

        for satir in open(os.path.join(BURASI, "ders", dosya), encoding="utf-8").read().split("\n"):
            if satir.startswith("@ "):
                if govde or sorulari:
                    bitir()
                    hedefler, govde, sorulari = [], [], []
                dersler_, konu_ = satir[2:].split(" ; ")
                hedefler += [(d.strip(), konu_.strip()) for d in dersler_.split(",")]
            elif satir.startswith("? "):
                sorulari.append(satir[2:])
            elif satir.strip():
                govde.append(satir.strip())
        bitir()


anlatim_oku()
agsOzet = {k["ad"]: k["ozet"] for d in ags["dersler"] for k in d["konular"]}
vat = [("Vatandaşlık: Anayasa Hukuku", 0), ("Vatandaşlık: 1982 Anayasası", 1),
       ("Vatandaşlık: Temel Hak ve Özgürlükler", 2), ("Vatandaşlık: Yasama", 3),
       ("Vatandaşlık: Yürütme", 4), ("Vatandaşlık: Yargı", 5)]
vatOzet = {k: adalet.ANAYASA["konular"][i][1] for k, i in vat}


def konular(ders_id):
    out = [(k, "") for k in konu_anlatim.get(ders_id, {})]
    for s in sorular:
        if s["ders"] == ders_id and s["konu"] not in [k for k, _ in out]:
            out.append((s["konu"], agsOzet.get(s["konu"]) or vatOzet.get(s["konu"], "")))
    return out


for id, sinav, test, ad in [
        ("ales-sayisal", "ALES", "sayisal", "ALES Sayısal"), ("ales-sozel", "ALES", "sozel", "ALES Sözel"),
        ("kpss-turkce", "KPSS", "gy", "KPSS Türkçe"), ("kpss-matematik", "KPSS", "gy", "KPSS Matematik"),
        ("kpss-tarih", "KPSS", "gk", "KPSS Tarih"), ("kpss-cografya", "KPSS", "gk", "KPSS Coğrafya"),
        ("kpss-vatandaslik", "KPSS", "gk", "KPSS Vatandaşlık")]:
    ders(id, sinav, test, ad, konular(id))

# --- Denemeler: aynı sınavın denemelerinde soru tekrarı olmaz --------------
denemeler = []


def deneme_uret(sinav, ad, adet, dagilim):
    havuz = {}
    for d in dagilim:
        l = [s["id"] for s in sorular if s["ders"] == d]
        random.Random(d).shuffle(l)
        havuz[d] = l
    for n in range(adet):
        ids = []
        for d, kac in dagilim.items():
            al = havuz[d][n * kac:(n + 1) * kac]
            assert len(al) == kac, (d, len(havuz[d]))
            ids += al
        denemeler.append({"id": f"{sinav.lower()}-{len([x for x in denemeler if x['sinav'] == sinav]) + 1}",
                          "sinav": sinav, "ad": f"{ad} {n + 1}" if adet > 1 else ad, "sorular": ids})


deneme_uret("ALES", "ALES denemesi", 2, {"ales-sayisal": 50, "ales-sozel": 50})
deneme_uret("KPSS", "KPSS GY-GK denemesi", 2, {
    "kpss-turkce": 30, "kpss-matematik": 30, "kpss-tarih": 26, "kpss-cografya": 18, "kpss-vatandaslik": 9})
for d in dersler:
    if d["sinav"] == "AOF":
        deneme_uret("AOF", d["ad"], 1, {d["id"]: 20})

# Her konunun anlatımı var; dersler konu adlarını anlatım sırasıyla taşır.
SIRA = {"aof-turkdili": ["Dil ve Türkçenin Yeri", "Türkçenin Tarihî Gelişimi", "Ses Bilgisi", "Biçim Bilgisi",
                         "Söz Varlığı", "Yazım Kuralları", "Noktalama", "Türkçenin Güncel Sorunları"]}
for d in dersler:
    ka = konu_anlatim[d["id"]]
    ka = {k: ka[k] for k in SIRA.get(d["id"], ka)}
    sira = {k: i for i, k in enumerate(ka)}
    d["konular"] = sorted(d["konular"], key=lambda k: sira.get(k["ad"], 99))
    ad = {k["ad"] for k in d["konular"]}
    d["konular"] += [{"ad": k, "ozet": ""} for k in ka if k not in ad]
    d["konular"].sort(key=lambda k: sira.get(k["ad"], 99))
    for k in d["konular"]:
        assert k["ad"] in ka, (d["id"], k["ad"])
        k["anlatim"] = ka[k["ad"]]
        k["ozet"] = ""
        assert any(s["ders"] == d["id"] and s["konu"] == k["ad"] for s in sorular), k["ad"]

# --- Denetim --------------------------------------------------------------
ids = [s["id"] for s in sorular]
assert len(set(ids)) == len(ids)
for d in dersler:
    ks = {k["ad"] for k in d["konular"]}
    l = [s for s in sorular if s["ders"] == d["id"]]
    assert l and all(s["konu"] in ks for s in l), d["id"]
    pay = max(sum(s["cevap"] == i for s in l) for i in range(5)) / len(l)
    assert len(l) < 15 or pay <= 0.42, (d["id"], pay)
    metin = [s["soru"] for s in l]
    assert len(set(metin)) == len(metin), (d["id"], [x for x in metin if metin.count(x) > 1])
    print(d["id"], len(d["konular"]), len(l), round(pay, 2))
with open(os.path.join(KOK, "assets/hazirlik_icerik.json"), "w", encoding="utf-8") as f:
    json.dump({"dersler": dersler, "anlatimlar": anlatimlar, "sorular": sorular, "denemeler": denemeler},
              f, ensure_ascii=False, indent=0)
print(len(anlatimlar), "anlatım,", len(sorular), "soru,", len(denemeler), "deneme")
