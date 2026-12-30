# -*- coding: utf-8 -*-
"""Konu konu matematik soruları: yanıt ve çözüm koddan hesaplanır.
Her üreteç (soru, doğru, [çeldiriciler], açıklama) döndürür."""
import math
import random
from fractions import Fraction as F

M, G = "Matematik: ", "Geometri: "


def yaz(x):
    if isinstance(x, F):
        return str(x.numerator) if x.denominator == 1 else f"{x.numerator}/{x.denominator}"
    return str(x)


def temel(r):
    if r.random() < .5:
        n, k = r.choice([5, 7]), r.choice([1, 2]); o = r.randint(12, 40)
        if k == 2 and r.random() < .5: o |= 1
        t = o * n; ad = "ardışık tam sayının" if k == 1 else ("ardışık tek sayının" if o % 2 else "ardışık çift sayının")
        d = o + k * (n // 2)
        return f"Toplamı {t} olan {n} {ad} en büyüğü kaçtır?", d, [o, d + k, d - k, d + 2 * k, o - k], f"Ortanca {t} / {n} = {o}. En büyüğü {o} + {k * (n // 2)} = {d}."
    n = r.randint(15, 45); d = n * (n + 1) // 2
    return f"1'den {n}'e kadar olan doğal sayıların toplamı kaçtır?".replace("'e kadar", " sayısına kadar"), d, [d + n, d - n, d + 1, n * n, d + 2 * n], f"{n} × {n + 1} / 2 = {d}."


def basamak(r):
    a, b = r.randint(2, 9), r.randint(1, 8)
    if a <= b: return None
    if r.random() < .5:
        f = 9 * (a - b); return f"Rakamları farklı iki basamaklı AB sayısı, BA sayısından {f} fazladır.\nBuna göre A - B kaçtır?", a - b, [a - b + 1, a - b + 2, a - b + 3, abs(a - b - 1) or 9, 9 - (a - b) + 9], f"AB - BA = 9 × (A - B) = {f}, A - B = {a - b}."
    return f"AB ve BA iki basamaklı sayılardır.\nAB + BA = {11 * (a + b)} olduğuna göre A + B kaçtır?", a + b, [a + b + 1, a + b - 1, a + b + 2, a + b - 2], f"AB + BA = 11 × (A + B) olduğundan A + B = {a + b}."


def bolme(r):
    if r.random() < .5:
        b, q = r.randint(7, 19), r.randint(8, 25); k = r.randint(1, b - 1); s = b * q + k
        return f"Bir doğal sayının {b} ile bölümünden bölüm {q}, kalan {k} olduğuna göre bu sayı kaçtır?", s, [s + b, s - k, s - b, s + k, b * q + b], f"Bölünen = {b} × {q} + {k} = {s}."
    m = r.choice([5, 7, 9]); a, b = r.randint(1, m - 1), r.randint(1, m - 1); d = (a * b) % m
    return f"A sayısının {m} ile bölümünden kalan {a}, B sayısının {m} ile bölümünden kalan {b}'dir.\nBuna göre A × B çarpımının {m} ile bölümünden kalan kaçtır?".replace("'dir.", " olmaktadır."), d, [x for x in range(m) if x != d], f"Kalanlar çarpılır: {a} × {b} = {a * b}; {m} ile bölümünden kalan {d}."


def ebob(r):
    g = r.choice([4, 6, 8, 12, 15]); a, b = r.choice([(2, 3), (3, 4), (3, 5), (4, 5), (2, 5), (5, 7)]); x, y = a * g, b * g
    if r.random() < .5:
        s = 2 * (a + b)
        return f"Kenar uzunlukları {x} metre ve {y} metre olan dikdörtgen biçimindeki tarlanın çevresine, köşelere de gelecek biçimde eşit aralıklarla en az kaç ağaç dikilebilir?", s, [s + 2, s - 2, s + 4, a + b, s + 1], f"Aralık EBOB({x}, {y}) = {g} metre. Çevre {2 * (x + y)} metre; {2 * (x + y)} / {g} = {s} ağaç."
    e = x * y // math.gcd(x, y)
    return f"İki sulama motoru sırasıyla {x} ve {y} dakikada bir çalışıyor. İkisi birlikte çalıştıktan en az kaç dakika sonra yeniden birlikte çalışır?", e, [2 * e, e + g, x + y, e - g, x * y], f"EKOK({x}, {y}) = {e} dakika."


def rasyonel(r):
    a, b, c = F(1, r.choice([2, 3, 4])), F(r.choice([1, 2, 3]), r.choice([5, 6, 4])), F(r.choice([1, 2]), r.choice([3, 5]))
    d = (a + b) / c
    return f"({yaz(a)} + {yaz(b)}) ÷ ({yaz(c)}) işleminin sonucu kaçtır?", yaz(d), [yaz((a + b) * c), yaz(a + b / c), yaz(1 / d), yaz(d + 1), yaz(a + b)], f"Parantez {yaz(a + b)}. {yaz(c)} ters çevrilip çarpılır: {yaz(a + b)} × {yaz(1 / c)} = {yaz(d)}."


def esitsizlik(r):
    a, b, c = r.randint(2, 5), r.randint(1, 9), r.randint(20, 45); n = (c - b - 1) // a if (c - b) % a == 0 else (c - b) // a
    return f"{a}x + {b} < {c} eşitsizliğini sağlayan en büyük tam sayı kaçtır?", n, [n + 1, n - 1, n + 2, n - 2], f"{a}x < {c - b}, x < {yaz(F(c - b, a))}. En büyük tam sayı {n}."


def mutlak(r):
    a, b = r.randint(2, 9), r.randint(3, 8)
    if r.random() < .5:
        return f"|x - {a}| = {b} denkleminin köklerinin çarpımı kaçtır?", (a + b) * (a - b), [(a + b) * (b - a) if a != b else 1, 2 * a, a * a + b * b, (a + b) * (a - b) + 2, -(a * b)], f"x = {a + b} veya x = {a - b}. Çarpım {(a + b) * (a - b)}."
    return f"|x - {a}| ≤ {b} eşitsizliğini sağlayan kaç tam sayı vardır?", 2 * b + 1, [2 * b, 2 * b - 1, 2 * b + 2, b + 1, b], f"{a - b} ≤ x ≤ {a + b}; {2 * b} + 1 = {2 * b + 1} tam sayı."


UST = str.maketrans("0123456789-", "⁰¹²³⁴⁵⁶⁷⁸⁹⁻")


def u(n): return str(n).translate(UST)


def uslu(r):
    t = r.choice([2, 3, 5]); n = r.randint(3, 6)
    if r.random() < .5:
        k = {2: 2, 3: 3, 5: 5}[t]; top = " + ".join([f"{t}{u(n)}"] * k)
        return f"{top} toplamı aşağıdakilerden hangisine eşittir?", f"{t}{u(n + 1)}", [f"{t}{u(k * n)}", f"{t * k}{u(n)}", f"{t}{u(n + 2)}", f"{t * k}{u(k * n)}"], f"{k} × {t}{u(n)} = {t}{u(1)} × {t}{u(n)} = {t}{u(n + 1)}."
    b = r.choice([2, 3]); m = r.randint(2, 4); taban = t ** b
    return f"{taban}ˣ = {t ** (b * m)} olduğuna göre x kaçtır?", m, [m + 1, m + 2, b * m if b * m != m else m + 5, m - 1], f"{taban} = {t}{u(b)}, {t ** (b * m)} = {t}{u(b * m)}. {b}x = {b * m}, x = {m}."


def koklu(r):
    k = r.choice([2, 3, 5]); a, b, c = r.sample([2, 3, 4, 5, 6, 7], 3); d = a + b - c
    if d <= 1: return None
    return f"√{a * a * k} + √{b * b * k} - √{c * c * k} işleminin sonucu kaçtır?", f"{d}√{k}", [f"{d + 1}√{k}", f"{a + b + c}√{k}", f"{d}√{k * 2 if k != 2 else 3}", f"{d + 2}√{k}"], f"{a}√{k} + {b}√{k} - {c}√{k} = {d}√{k}."


def carpan(r):
    if r.random() < .5:
        a = r.choice([51, 73, 88, 101, 64]); f = r.randint(2, 5); b = a - f; d = f * (a + b)
        return f"{a}² - {b}² işleminin sonucu kaçtır?", d, [f * f, d + f, d - f, (a + b), d + 10] if f * f != d else None, f"({a} - {b}) × ({a} + {b}) = {f} × {a + b} = {d}."
    s, p = r.randint(6, 12), r.randint(3, 8); d = s * s - 2 * p
    return f"a + b = {s} ve a × b = {p} olduğuna göre a² + b² kaçtır?", d, [s * s, s * s + 2 * p, s * s - p, d - 2], f"(a + b)² - 2ab = {s * s} - {2 * p} = {d}."


def oran(r):
    a, b, c = r.choice([(2, 3, 4), (1, 2, 3), (2, 3, 5), (3, 4, 5), (1, 3, 4)]); k = r.randint(12, 45) * 10
    if r.random() < .6:
        return f"{(a + b + c) * k} lira {a}, {b} ve {c} sayılarıyla doğru orantılı olarak paylaştırılıyor. En büyük pay kaç liradır?", c * k, [b * k, a * k, (c + 1) * k, (a + b) * k if a + b != c else (c + 2) * k, (c + 3) * k], f"{a}k + {b}k + {c}k = {(a + b + c) * k}, k = {k}. En büyük pay {c} × {k} = {c * k}."
    i, g = r.choice([(6, 12), (8, 15), (5, 12), (4, 9), (10, 6)]); y = r.choice([x for x in (2, 3, 4, 5, 6, 9, 12, 15, 20) if i * g % x == 0 and x != i]); d = i * g // y
    return f"Eş güçteki {i} işçinin {g} günde yaptığı işi aynı güçteki {y} işçi kaç günde yapar?", d, [d + 2, d + 5, g + abs(i - y), d + 1, max(1, d - 1)], f"İşçi ile gün ters orantılıdır: {i} × {g} = {y} × gün, gün = {d}."


def denklem(r):
    x, y = r.randint(3, 12), r.randint(2, 10); a, b = r.randint(2, 4), r.randint(2, 5)
    if a == b: return None
    return f"{a}x + {b}y = {a * x + b * y}\n{b}x + {a}y = {b * x + a * y}\nolduğuna göre x + y kaçtır?", x + y, [x + y + 1, x + y - 1, x + y + 3, (a + b), x + y + 5], f"Denklemler toplanır: {a + b}(x + y) = {(a + b) * (x + y)}, x + y = {x + y}."


def kesir(r):
    p, q = r.choice([(3, 4), (4, 3), (5, 4), (3, 2), (2, 5), (4, 5)]); x = r.randint(4, 15) * 10; t = p * q * x; kal = t * (p - 1) * (q - 1) // (p * q)
    return f"Bir çiftçi ürününün 1/{p}'ini pazarda, kalanın 1/{q}'ini kooperatife satıyor. Geriye {kal} kilogram ürünü kaldığına göre başlangıçta kaç kilogram ürünü vardı?".replace("'ini", " kadarını"), t, [t + 10 * p, t - x, t + x, kal * 2 if kal * 2 != t else t + 7 * x, kal + x if kal + x != t else t + 3 * x], f"Ürün {p * q}x olsun. Önce {q}x, sonra kalan {(p - 1) * q}x içinden {p - 1}x satılır; {(p - 1) * (q - 1)}x = {kal}, x = {x}. Tamamı {t} kg."


def yas(r):
    o, t, k = r.randint(4, 12), r.randint(3, 9), r.choice([2, 3, 4]); b = k * (o + t) - t
    if b < o + 18: return None
    return f"Bir baba {b}, oğlu {o} yaşındadır.\nKaç yıl sonra babanın yaşı oğlunun yaşının {k} katı olur?", t, [t + 1, t + 2, t - 1, t + 4, t + 3], f"{b} + t = {k} × ({o} + t), {b} - {k * o} = {k - 1}t, t = {t}."


def yuzde(r):
    a = r.randint(2, 20) * 100; k, i = r.choice([20, 25, 30, 40, 50, 60]), r.choice([10, 20]); s = F(a * (100 + k) * (100 - i), 10000)
    if s.denominator != 1: return None
    s = int(s); kar = s - a
    if r.random() < .5 and kar > 0:
        return f"{a} liraya alınan bir ürün %{k} kârla etiketleniyor, sonra etiket üzerinden %{i} indirimle satılıyor.\nBu satıştan kaç lira kâr edilir?", kar, [a * (k - i) // 100 if a * (k - i) // 100 != kar else kar + 50, a * k // 100, kar + a // 100, kar + a // 20, kar + a // 10], f"Etiket {a * (100 + k) // 100}, satış {s} lira. Kâr {kar} lira."
    n = F((100 + k) * (100 - i), 100) - 100
    if n.denominator != 1 or n <= 0: return None
    n = int(n)
    return f"Fiyatı önce %{k} artırılan, sonra yeni fiyatı üzerinden %{i} indirilen ürünün son fiyatı ilk fiyatına göre yüzde kaç artmıştır?", n, [k - i if k - i != n else n + 3, n + 2, n + 5, k + i, n + 4], f"100 lira {100 + k}, sonra {100 + n} lira olur. Artış %{n}."


def hareket(r):
    a, b = r.sample([50, 60, 70, 80, 90, 100], 2); t = r.randint(2, 6)
    if r.random() < .5:
        y = (a + b) * t
        return f"Aralarında {y} km uzaklık bulunan iki araç, saatte {a} km ve {b} km hızla aynı anda birbirine doğru yola çıkıyor. Kaç saat sonra karşılaşırlar?", t, [t + 1, t + 2, t - 1, t + 3, t + 4], f"Hızlar toplanır: {y} / ({a} + {b}) = {t} saat."
    a, b = max(a, b), min(a, b); y = (a - b) * t
    return f"Saatte {b} km hızla giden bir traktörün {y} km gerisindeki otomobil saatte {a} km hızla aynı yönde gidiyor.\nOtomobil traktöre kaç saatte yetişir?".replace("traktörün", "aracın").replace("traktöre", "araca"), t, [t + 1, t + 2, t - 1, t + 3, t + 4], f"Hız farkı {a - b}; {y} / {a - b} = {t} saat."


def isci(r):
    a, b = r.choice([(6, 12), (10, 15), (12, 24), (20, 30), (6, 3), (9, 18), (15, 30), (12, 4), (8, 24), (14, 35)]); d = a * b // (a + b)
    if r.random() < .6:
        return f"Bir tarlayı birinci işçi {a} günde, ikinci işçi {b} günde tek başına çapalıyor. İkisi birlikte kaç günde çapalar?", d, [d + 1, d + 2, (a + b) // 2, d + 4, max(1, d - 1)], f"1/{a} + 1/{b} = 1/{d}; {d} günde biter."
    a, b = min(a, b), max(a, b); d = a * b // (b - a)
    if a * b % (b - a): return None
    return f"Boş bir havuzu musluk {a} saatte dolduruyor, dipteki gider dolu havuzu {b} saatte boşaltıyor.\nİkisi birlikte açılırsa boş havuz kaç saatte dolar?", d, [d + 2, a + b, d + 4, b - a if b - a != d else d + 6, a * b // (a + b)], f"1/{a} - 1/{b} = 1/{d}; {d} saatte dolar."


def karisim(r):
    m, n = r.choice([(20, 30), (30, 60), (40, 60), (20, 80), (30, 20), (10, 40), (50, 50)]); p, q = r.sample([10, 20, 30, 40, 50, 60], 2); y = F(m * p + n * q, m + n)
    if y.denominator != 1 or y in (p, q): return None
    y = int(y)
    return f"Tuz oranı %{p} olan {m} litre su ile tuz oranı %{q} olan {n} litre su karıştırılıyor. Yeni karışımın tuz oranı yüzde kaçtır?", y, [y + 2, y - 2, y + 4, y - 4, y + 6], f"{m} × {p} + {n} × {q} = {m * p + n * q}; {m * p + n * q} / {m + n} = {y}."


def kume(r):
    k, a, b, h = r.randint(4, 12), r.randint(8, 20), r.randint(6, 18), r.randint(2, 8); t = a + b + k + h
    return f"{t} kişilik bir grupta {a + k} kişi traktör, {b + k} kişi biçerdöver kullanabiliyor; {h} kişi ikisini de kullanamıyor.\nİkisini de kullanabilen kaç kişi vardır?", k, [k + 1, k + 2, k - 1, k + h, k + 3], f"En az birini kullanan {t - h}. {a + k} + {b + k} - {t - h} = {k}."


def fonk(r):
    a, b, c, d, x = r.randint(2, 5), r.randint(1, 7), r.randint(2, 4), r.randint(1, 5), r.randint(1, 5); g = c * x - d; f = a * g + b; t = c * (a * x + b) - d
    return f"f(x) = {a}x + {b} ve g(x) = {c}x - {d} olduğuna göre (f ∘ g)({x}) kaçtır?", f, [t if t != f else f + 6, f + 1, f - 2, g, f + 3], f"g({x}) = {g}, f({g}) = {a} × {g} + {b} = {f}."


def perm(r):
    n, k = r.randint(5, 9), r.choice([2, 3]); c, p = math.comb(n, k), math.perm(n, k)
    if r.random() < .5: return f"{n} kişi arasından {k} kişilik bir ekip kaç farklı biçimde seçilir?", c, [p, n * k, c + n, c - k, c + k], f"Sıra önemsizdir: C({n}, {k}) = {c}."
    u_ = "başkan ve yardımcı" if k == 2 else "başkan, yardımcı ve sayman"
    return f"{n} üyeli bir kooperatif yönetiminden {u_} kaç farklı biçimde seçilir?", p, [c, n * k, p + n, p - n, n ** k], f"Görevler farklı, sıra önemlidir: {' × '.join(str(n - i) for i in range(k))} = {p}."


def olasilik(r):
    a, b = r.randint(3, 6), r.randint(2, 6); n = a + b; d = F(a * (a - 1), n * (n - 1))
    return f"İçinde {a} kırmızı, {b} mavi top bulunan torbadan geri konmadan art arda iki top çekiliyor. İkisinin de kırmızı olma olasılığı kaçtır?", yaz(d), [yaz(F(a * a, n * n)), yaz(F(a, n)), yaz(1 - d), yaz(F(b * (b - 1), n * (n - 1))), yaz(F(2 * a * b, n * (n - 1)))], f"{a}/{n} × {a - 1}/{n - 1} = {yaz(d)}."


def veri(r):
    l = sorted(r.sample(range(3, 30), 5)); s = sum(l)
    if r.random() < .5:
        k = l[:]; r.shuffle(k); return f"{', '.join(map(str, k))} verilerinin ortancası (medyanı) kaçtır?", l[2], [k[2] if k[2] != l[2] else l[2] + 1, l[1], l[3], l[4] - l[0], l[2] + 2], f"Sıralanınca {', '.join(map(str, l))}; ortadaki {l[2]}."
    o, n, y = r.randint(12, 25), r.randint(4, 7), r.randint(1, 3); x = (o + y) * (n + 1) - o * n
    return f"{n} sayının aritmetik ortalaması {o}'dir. Bu sayılara hangi sayı eklenirse ortalama {o + y} olur?".replace("'dir.", " olarak veriliyor."), x, [x - 1, x + 2, o + y, x + 5, x - 3], f"Eski toplam {o * n}, yeni toplam {(o + y) * (n + 1)}. Fark {x}."


def mod(r):
    if r.random() < .5:
        g = ["pazartesi", "salı", "çarşamba", "perşembe", "cuma", "cumartesi", "pazar"]; i, n = r.randrange(7), r.randint(30, 200)
        if n % 7 == 0: return None
        return f"Bugün günlerden {g[i]} olduğuna göre {n} gün sonra hangi gündür?", g[(i + n) % 7], [x for x in g if x != g[(i + n) % 7]][:5], f"{n} = 7 × {n // 7} + {n % 7}. {n % 7} gün ileri sayılır: {g[(i + n) % 7]}."
    t = r.choice([2, 3, 7, 8]); n = r.randint(15, 60); d = pow(t, n, 10); c = [pow(t, i, 10) for i in range(1, 5)]
    return f"{t}{u(n)} sayısının birler basamağındaki rakam kaçtır?", d, [x for x in c if x != d] + [x for x in (5, 0) if x != d], f"Son rakamlar {', '.join(map(str, c))} diye dörtte bir yinelenir. Üs olan {n} sayısının 4 ile bölümünden kalan {n % 4}; son rakam {d}."


def grafik(r):
    a = r.choice([40, 50, 80, 100, 120, 200]); p = r.choice([10, 20, 25, 30, 50]); 
    if r.random() < .5:
        b = F(a * (100 + p), 100)
        if b.denominator != 1: return None
        return f"Bir çiftlikte üretim ilk yıl {a} ton, ikinci yıl {b} tondur. Üretim yüzde kaç artmıştır?", p, [p + 5, p - 5, int(b) - a if int(b) - a != p else p + 15, p + 10, p + 20], f"Artış {int(b) - a}; {int(b) - a} / {a} = %{p}."
    d = r.choice([45, 60, 72, 90, 120, 150]); t = r.choice([720, 1080, 1440, 360]); v = t * d // 360
    return f"Toplam {t} dekar ekili alanı gösteren daire grafiğinde arpanın dilimi {d} derecedir. Arpa ekili alan kaç dekardır?", v, [v + 20, v - 20, v + 40, d if d != v else v + 60, v + 30], f"{t} × {d} / 360 = {v} dekar."


def mantik(r):
    t = r.randrange(3)
    if t == 0:
        a, f = r.randint(2, 9), r.randint(2, 4); l = [a]; k = f
        for _ in range(5): l.append(l[-1] + k); k += f
        return f"{', '.join(map(str, l[:5]))}, ?\nDizisinde soru işareti yerine hangi sayı gelmelidir?", l[5], [l[5] + 1, l[5] - f, l[5] + f, l[5] + 2 * f, l[5] - 1], f"Farklar {f}'er büyür: {', '.join(str(l[i + 1] - l[i]) for i in range(5))}. Sonraki {l[5]}.".replace(f"{f}'er büyür", f"her adımda {f} artar")
    if t == 1:
        a, b = r.randint(1, 4), r.randint(3, 7); l = [a, b]
        for _ in range(4): l.append(l[-1] + l[-2])
        return f"{', '.join(map(str, l[:5]))}, ?\nDizisinde soru işareti yerine hangi sayı gelmelidir?", l[5], [l[5] + 1, l[5] - 2, 2 * l[4], l[5] + 3, l[5] - 1], f"Her sayı önceki ikisinin toplamıdır: {l[3]} + {l[4]} = {l[5]}."
    k, e, x = r.randint(2, 5), r.randint(1, 9), r.randint(4, 15)
    return f"Bir makine kendisine verilen sayıyı {k} ile çarpıp {e} çıkarıyor. Makineden {k * x - e} çıktığına göre verilen sayı kaçtır?", x, [x + 1, x + 2, x - 1, x + k + 2, x - 2], f"Tersten: ({k * x - e} + {e}) / {k} = {x}."


def ucgen(r):
    if r.random() < .5:
        a, b, c = [k * z for k in [r.randint(1, 5)] for z in r.choice([(3, 4, 5), (5, 12, 13), (8, 15, 17)])]; d = a * b // 2
        if r.random() < .5: return f"Dik kenarları {a} cm ve {b} cm olan dik üçgenin hipotenüsü kaç cm'dir?", c, [c + 1, c + 2, a + b, c - 1, c + 3], f"{a}² + {b}² = {c}²."
        return f"Hipotenüsü {c} cm, bir dik kenarı {a} cm olan dik üçgenin alanı kaç santimetrekaredir?", d, [a * b, d + a, a * c // 2 if a * c // 2 != d else d + 3, d + b, d - a if d - a > 0 else d + 2 * b], f"Öteki dik kenar {b}. Alan {a} × {b} / 2 = {d}."
    a, b = r.randint(35, 80), r.randint(25, 70); d = a + b
    return f"Bir üçgenin iki iç açısı {a} ve {b} derecedir. Üçüncü köşedeki dış açı kaç derecedir?", d, [180 - d if 180 - d != d else d + 7, 180 - a, 180 - b, d + 10, d - 10], f"Dış açı, komşu olmayan iki iç açının toplamıdır: {a} + {b} = {d}."


def dortgen(r):
    if r.random() < .5:
        x, k = r.randint(4, 15), r.choice([2, 3, 4]); c = 2 * x * (k + 1); d = k * x * x
        return f"Boyu eninin {k} katı olan dikdörtgen biçimindeki bahçenin çevresi {c} metredir. Alanı kaç metrekaredir?", d, [d + x, c * x if c * x != d else d + 9, d + 2 * x, k * x, d - x], f"En x ise {2 * (k + 1)}x = {c}, x = {x}. Alan {x} × {k * x} = {d}."
    n = r.choice([5, 6, 8, 9, 10, 12, 15, 18]); d = 180 - 360 // n
    return f"Bir iç açısı {d} derece olan düzgün çokgen kaç kenarlıdır?", n, [n + 1, n + 2, n - 1, n + 4, n - 2], f"Dış açı 180 - {d} = {360 // n}. 360 / {360 // n} = {n}."


def cember(r):
    if r.random() < .5:
        ry, a = r.choice([(6, 60), (6, 120), (12, 30), (12, 90), (10, 36), (9, 40), (12, 60), (10, 72)]); d = ry * ry * a // 360
        return f"Yarıçapı {ry} cm, merkez açısı {a} derece olan daire diliminin alanı kaç santimetrekaredir?", f"{d}π", [f"{d * 2}π", f"{ry * a // 180 if ry * a // 180 not in (d, 2 * d) else d + 5}π", f"{d + 3}π", f"{ry * ry}π", f"{d + 1}π"], f"π × {ry}² × {a} / 360 = {d}π."
    m, y, ry = [k * z for k in [r.randint(1, 4)] for z in r.choice([(3, 4, 5), (5, 12, 13), (4, 3, 5), (8, 15, 17)])]
    return f"Yarıçapı {ry} cm olan çemberde, merkeze uzaklığı {m} cm olan kirişin uzunluğu kaç cm'dir?", 2 * y, [y, 2 * y + 2, 2 * ry, 2 * m if m != y else y + 5, 2 * y - 1], f"Kirişin yarısı {ry}² - {m}² = {y}² olduğundan {y}; tamamı {2 * y}."


def kati(r):
    a, b, h = r.randint(2, 6), r.randint(2, 6), r.randint(1, 4)
    if r.random() < .5: 
        d = a * b * h * 1000; return f"Taban kenarları {a} m ve {b} m, yüksekliği {h} m olan dikdörtgenler prizması biçimindeki depo kaç litre su alır?", d, [d // 10, d * 10, d + 1000, (a + b + h) * 1000 if (a + b + h) * 1000 != d else d + 3000, d + 2000], f"{a} × {b} × {h} = {a * b * h} metreküp = {d} litre."
    d = 3 * (h + 1) ** 2 * (a + 1); ry, y = h + 1, 3 * (a + 1); d = ry * ry * y // 3
    return f"Taban yarıçapı {ry} cm, yüksekliği {y} cm olan koninin hacmi kaç santimetreküptür?", f"{d}π", [f"{3 * d}π", f"{2 * d}π", f"{ry * y if ry * y not in (d, 2 * d, 3 * d) else d + 7}π", f"{d + 2}π", f"{d + 4}π"], f"π × {ry}² × {y} / 3 = {d}π."


def analitik(r):
    a, b, m = r.randint(-3, 4), r.randint(-3, 5), r.randint(2, 5); 
    if r.random() < .5:
        p, q, c = [k * z for k in [r.randint(1, 3)] for z in r.choice([(3, 4, 5), (5, 12, 13), (4, 3, 5)])]
        return f"A({a}, {b}) ve B({a + p}, {b + q}) noktaları arasındaki uzaklık kaç birimdir?", c, [p + q, c + 1, c - 1, c + 2, c + 3], f"Farklar {p} ve {q}; √({p}² + {q}²) = {c}."
    n = b - m * a; x = a + r.randint(1, 4)
    return f"Eğimi {m} olan ve A({a}, {b}) noktasından geçen doğru üzerinde, x koordinatı {x} olan noktanın y koordinatı kaçtır?", m * x + n, [m * x + n + 1, m * x, b + m if b + m != m * x + n else b - m, m * x + n - 2, m * x + n + 3], f"x, {x - a} artar; y, {m} × {x - a} = {m * (x - a)} artar: {b} + {m * (x - a)} = {m * x + n}.".replace("+ -", "- ")


URETECLER = {
    M + "Temel Kavramlar": temel, M + "Sayı Basamakları": basamak, M + "Bölme ve Bölünebilme": bolme, M + "EBOB-EKOK": ebob,
    M + "Rasyonel Sayılar": rasyonel, M + "Basit Eşitsizlikler": esitsizlik, M + "Mutlak Değer": mutlak, M + "Üslü Sayılar": uslu,
    M + "Köklü Sayılar": koklu, M + "Çarpanlara Ayırma": carpan, M + "Oran-Orantı": oran, M + "Denklem Çözme": denklem,
    M + "Sayı-Kesir Problemleri": kesir, M + "Yaş Problemleri": yas, M + "Yüzde-Kâr-Zarar": yuzde, M + "Hareket Problemleri": hareket,
    M + "İşçi-Havuz Problemleri": isci, M + "Karışım Problemleri": karisim, M + "Kümeler": kume, M + "Fonksiyonlar": fonk,
    M + "Permütasyon-Kombinasyon": perm, M + "Olasılık": olasilik, M + "Veri-İstatistik": veri, M + "İşlem ve Modüler Aritmetik": mod,
    M + "Tablo-Grafik Yorumlama": grafik, M + "Sayısal Mantık": mantik, G + "Açılar ve Üçgenler": ucgen,
    G + "Dörtgenler ve Çokgenler": dortgen, G + "Çember ve Daire": cember, G + "Katı Cisimler": kati, G + "Analitik": analitik,
}


def yerlestir(r, d, cc):
    """Dört çeldirici seçer; tam sayı yanıtın sıradaki yeri eşit dağılır."""
    if not isinstance(d, int) or not all(c.lstrip("-").isdigit() for c in cc):
        return cc[:4]
    k, b = [int(c) for c in cc if int(c) < d], [int(c) for c in cc if int(c) > d]
    adim = max(1, abs(d) // 12)
    if abs(d) >= 100 and d % 10 == 0: adim = max(10, adim // 10 * 10)
    alt = r.randrange(5)
    while len(k) < alt:
        y = min(k + [d]) - adim
        if y <= 0 < d: break
        k.append(y)
    alt = min(alt, len(k))
    while len(b) < 4 - alt:
        b.append(max(b + [d]) + adim)
    return [str(x) for x in k[:alt] + b[:4 - alt]]


def uret(konu, adet=8, kaynak=None):
    kaynak = kaynak or URETECLER
    r = random.Random(konu); out, gor = [], set()
    for _ in range(4000):
        if len(out) == adet: break
        x = kaynak[konu](r)
        if not x or not x[2]: continue
        s, d, c, a = x
        cc = []
        for y in map(yaz, c):
            if y != yaz(d) and y not in cc: cc.append(y)
        # Yaş, kişi, gün gibi yanıtlar negatif çeldirici almasın
        if not str(d).startswith("-") and "|" not in s and "A(" not in s and "f(" not in s:
            cc = [y for y in cc if not y.startswith("-") and y != "0" or konu.endswith("Aritmetik") or "kalan kaç" in s]
        if len(cc) < 4 or s in gor: continue
        gor.add(s); r.shuffle(cc); out.append((s, yaz(d), yerlestir(r, d, cc), a))
    assert len(out) == adet, (konu, len(out))
    return out


if __name__ == "__main__":
    for k in URETECLER:
        for s, d, c, a in uret(k)[:2]:
            print(k.split(": ")[1], "»", s.replace("\n", " / "), "=>", d, c, "|", a)
