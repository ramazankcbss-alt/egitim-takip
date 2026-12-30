# -*- coding: utf-8 -*-
"""ALES düzeyinde ikinci soru tipleri. Yanıtlar hesapla ya da bütün
durumlar denenerek bulunur."""
import math
from fractions import Fraction as F
from uretec import G, M, u, yaz


def _y(d, *ek):  # yakın sayılardan çeldirici
    return [x for x in ek if x != d] + [d + 1, d - 1, d + 2, d + 3, d + 4]


def temel(r):
    a, b = r.choice([12, 18, 20, 24, 30]), r.choice([15, 28, 36, 40, 42])
    l = [(a // y + y + b // y) for y in range(1, 60) if a % y == 0 and b % y == 0]
    if len(l) < 3: return None
    enb = r.random() < .5; d = max(l) if enb else min(l)
    return f"x, y ve z pozitif tam sayılardır.\nx · y = {a}\ny · z = {b}\nolduğuna göre x + y + z toplamı en {'çok' if enb else 'az'} kaçtır?", d, _y(d, *l), f"y, {a} ve {b} sayılarının ortak bölenidir. Ortak bölenler denenince toplamlar {', '.join(map(str, sorted(l)))} çıkar; en {'büyüğü' if enb else 'küçüğü'} {d}."


def basamak(r):
    if r.random() < .8:
        x = sorted(r.sample(range(1, 10), 3)); b, k = int("".join(map(str, x[::-1]))), int("".join(map(str, x))); d = b - k
        if x[2] - x[0] < 2: return None
        q = x[:]; r.shuffle(q)
        return f"{q[0]}, {q[1]} ve {q[2]} rakamları birer kez kullanılarak yazılabilen üç basamaklı en büyük ve en küçük sayının farkı kaçtır?", d, [d + 99, d - 99 if d > 99 else d + 9, d + 9, d - 9, b], f"En büyüğü {b}, en küçüğü {k}. Fark {d}; 99 × ({x[2]} - {x[0]}) ile de bulunur."
    k = r.randint(2, 8); l = [n for n in range(10, 100) if n == k * (n // 10 + n % 10)]
    if len(l) < 2: return None
    return f"Rakamları toplamının {k} katına eşit olan iki basamaklı sayıların toplamı kaçtır?", sum(l), _y(sum(l), sum(l) - l[0], sum(l) - l[-1], sum(l) + 9), f"10A + B = {k}A + {k}B eşitliğini sağlayanlar {', '.join(map(str, l))}. Toplam {sum(l)}."


def bolme(r):
    a, b = r.randint(1, 9), r.randint(1, 9); m = r.choice([15, 18, 36, 45, 12])
    s = {A for A in range(10) for B in range(10) if (1000 * a + 100 * A + 10 * b + B) % m == 0}
    if len(s) < 2: return None
    d = sum(s); p = {15: "3 ve 5", 18: "2 ve 9", 36: "4 ve 9", 45: "5 ve 9", 12: "3 ve 4"}[m]
    return f"Dört basamaklı {a}A{b}B sayısı {m} ile tam bölünebilmektedir.\nBuna göre A'nın alabileceği farklı değerlerin toplamı kaçtır?", d, _y(d, len(s), max(s)), f"{m} ile bölünme, {p} ile bölünmedir. B'nin uygun değerleri tek tek denenir; A {', '.join(map(str, sorted(s)))} olur. Toplam {d}."


def ebob(r):
    l = r.choice([(4, 6, 9), (3, 4, 5), (5, 6, 8), (6, 8, 9), (4, 5, 6), (8, 10, 12)]); k = r.randint(1, 3); e = math.lcm(*l)
    d = next(n for n in range(100, 1000) if n % e == k)
    return f"{l[0]}, {l[1]} ve {l[2]} ile bölündüğünde her seferinde {k} kalanını veren üç basamaklı en küçük doğal sayı kaçtır?", d, [d + k, d - k if d - k > 99 else d + 5, d + e, d + 1, d + 2 * e, d + 10], f"Sayının {k} eksiği EKOK = {e} sayısının katıdır. Üç basamaklı en küçük kat {d - k}; sayı {d}."


def rasyonel(r):
    a, b, c = r.randint(1, 3), r.randint(1, 4), r.randint(2, 5); i = F(c * b + 1, c); d = a + 1 / i
    return f"{a} + 1 / ({b} + 1/{c})\nişleminin sonucu kaçtır?", yaz(d), [yaz(a + i), yaz(1 / d), yaz(F(a + 1) / i), yaz(d + F(1, c)), yaz(d + 1)], f"Alttan başlanır: {b} + 1/{c} = {yaz(i)}. Tersi {yaz(1 / i)}. {a} + {yaz(1 / i)} = {yaz(d)}."


def esitsizlik(r):
    a, b, c, e = r.randint(-5, 0), r.randint(3, 8), r.randint(-4, 0), r.randint(2, 7); p, q = r.randint(2, 4), r.randint(2, 4); d = p * (b - 1) - q * (c + 1)
    return f"x ve y birer tam sayı olmak üzere\n{a} < x < {b}\n{c} < y < {e}\nolduğuna göre {p}x - {q}y ifadesi en çok kaçtır?", d, _y(d, p * b - q * c, p * (b - 1) + q * (e - 1), p * b - q * c - 1), f"x en büyük {b - 1}, y en küçük {c + 1} alınır: {p} × {b - 1} - {q} × ({c + 1}) = {d}."


def mutlak(r):
    a, b = sorted(r.sample(range(-6, 12), 2)); d = b - a
    if d < 4: return None
    s = lambda n: f"x - {n}" if n > 0 else (f"x + {-n}" if n < 0 else "x")
    return f"x bir gerçek sayı olduğuna göre |{s(a)}| + |{s(b)}| toplamının en küçük değeri kaçtır?", d, _y(d, abs(a + b), 0), f"Toplam, x'in {a} ve {b} noktalarına uzaklıkları toplamıdır. x bu iki sayının arasındayken en küçük olur: {b} - ({a}) = {d}."


def uslu(r):
    x, k = r.randint(1, 5), r.randint(1, 4); n = 3 * x + 2 * (x + k)
    return f"8ˣ · 4^(x + {k}) = 2{u(n)}\nolduğuna göre x kaçtır?", x, _y(x, x + 5), f"8 = 2³ ve 4 = 2². Üsler: 3x + 2x + {2 * k} = {n}, 5x = {5 * x}, x = {x}."


def koklu(r):
    k, a = r.choice([2, 3, 5, 6, 7, 10]), r.randint(1, 4); d = 2 * (k + a * a)
    return f"x = √{k} + {a}\ny = √{k} - {a}\nolduğuna göre x² + y² kaçtır?", d, _y(d, 2 * k, k - a * a, 4 * a, (k + a * a)), f"x + y = 2√{k}, x · y = {k} - {a * a} = {k - a * a}. x² + y² = {4 * k} - 2 × ({k - a * a}) = {d}."


def carpan(r):
    n = r.randint(3, 9)
    if r.random() < .5: return f"x - 1/x = {n} olduğuna göre x² + 1/x² kaçtır?", n * n + 2, [n * n - 2, n * n, 2 * n, n * n + 4, n * n + 1], f"İki yanın karesi: x² - 2 + 1/x² = {n * n}. Toplam {n * n + 2}."
    a, b = r.randint(5, 12), r.randint(2, 4); return f"a - b = {b} ve a² - b² = {a * b} olduğuna göre a kaçtır?", yaz(F(a + b, 2)), [yaz(F(a - b, 2)), yaz(F(a, 1)), yaz(F(a + b, 1)), yaz(F(a + b + 2, 2)), yaz(F(a + b + 4, 2))], f"(a - b)(a + b) = {a * b}, a + b = {a}. Toplanır: 2a = {a + b}."


def oran(r):
    (a, b), (c, e) = r.choice([((2, 3), (4, 5)), ((1, 2), (3, 4)), ((3, 4), (2, 5)), ((3, 5), (2, 3)), ((4, 3), (2, 5))]); L = math.lcm(b, c); x, y, z = a * L // b, L, e * L // c; g = math.gcd(math.gcd(x, y), z); x, y, z = x // g, y // g, z // g; k = r.randint(3, 12)
    return f"a / b = {a} / {b}\nb / c = {c} / {e}\na + b + c = {(x + y + z) * k}\nolduğuna göre c kaçtır?", z * k, _y(z * k, x * k, y * k, (z + 1) * k), f"b ortak yapılır: a, b, c sırasıyla {x}, {y}, {z} ile orantılı. {x + y + z}k = {(x + y + z) * k}, k = {k}, c = {z * k}."


def denklem(r):
    a, b = r.sample(range(1, 9), 2); s, p = a + b, a * b; d = a * a + b * b
    return f"x² - {s}x + {p} = 0 denkleminin kökleri x₁ ve x₂'dir.\nBuna göre x₁² + x₂² kaçtır?".replace("'dir.", " olarak veriliyor."), d, _y(d, s * s, s * s - p, s * s + 2 * p), f"Kökler toplamı {s}, çarpımı {p}. {s}² - 2 × {p} = {d}."


def kesir(r):
    p, e = r.choice([3, 4, 5]), r.randint(2, 9) * 10; x = r.randint(3, 15) * 30 * 2
    if x % p: return None
    kal = x - x // p - e
    if kal <= 0: return None
    return f"Bir kişi parasının 1/{p} kadarından {e} lira fazlasını harcayınca geriye {kal} lirası kalıyor. Bu kişinin başlangıçta kaç lirası vardı?", x, [x + e, x - e, kal + e, kal * p // (p - 1) if kal * p % (p - 1) == 0 else x + 30, x + 60, x - 30], f"Kalan, paranın {p - 1}/{p} kadarının {e} eksiğidir: {kal} + {e} = {kal + e} = {p - 1}/{p}x, x = {x}."


def yas(r):
    c = sorted(r.sample(range(2, 14), 3)); t = r.randint(2, 10); a = sum(c) + 2 * t
    if a < max(c) + 20: return None
    return f"Bir anne {a}, üç çocuğu {c[0]}, {c[1]} ve {c[2]} yaşındadır.\nKaç yıl sonra annenin yaşı çocuklarının yaşları toplamına eşit olur?", t, _y(t, 2 * t, a - sum(c)), f"{a} + t = {sum(c)} + 3t, 2t = {a - sum(c)}, t = {t}."


def yuzde(r):
    k, z = r.choice([20, 25, 30, 40, 50]), r.choice([10, 15, 20, 5]); a = r.randint(2, 15) * 100; s, d = a * (100 + k) // 100, a * (100 - z) // 100
    return f"Bir ürün {s} liraya satıldığında %{k} kâr ediliyor. Aynı ürün %{z} zararla kaç liraya satılır?", d, [s * (100 - z) // 100, a, d + a // 20, d - a // 20, s - a * z // 100, d + a // 10], f"Alış: {s} / 1,{str(k).rstrip('0')} = {a} lira. %{z} zararla satış {d} lira."


def hareket(r):
    if r.random() < .5:
        a, b = r.choice([(60, 40), (90, 60), (120, 60), (30, 60), (80, 120), (60, 20), (40, 120), (70, 105)]); d = F(2 * a * b, a + b)
        return f"Bir araç A'dan B'ye saatte {a} km, aynı yoldan B'den A'ya saatte {b} km hızla dönüyor.\nAracın gidiş dönüşteki ortalama hızı saatte kaç km'dir?", yaz(d), [yaz(F(a + b, 2)), yaz(d + 2), yaz(d - 3), yaz(d + 5), yaz(d - 5)], f"Eşit yollarda 2 × {a} × {b} / ({a} + {b}) = {yaz(d)}. Hızların ortalaması alınmaz."
    v, t, b = r.choice([20, 25, 30]), r.randint(20, 45), r.choice([100, 120, 150, 180, 200]); d = v * t - b
    return f"Saniyede {v} metre hızla giden {b} metre uzunluğundaki bir tren, bir tünele girmeye başladıktan {t} saniye sonra tünelden tamamen çıkıyor. Tünelin uzunluğu kaç metredir?", d, [v * t, d + 2 * b, d + 50, d - 50, d - 20], f"Alınan yol {v} × {t} = {v * t}; tünel ile trenin toplamıdır. {v * t} - {b} = {d}."


def isci(r):
    a, b, g = r.choice([(10, 15, 4), (12, 24, 6), (20, 30, 6), (12, 18, 6), (15, 30, 5), (10, 15, 2), (20, 30, 10), (12, 24, 4), (18, 36, 6), (24, 12, 2), (15, 10, 3)]); L = math.lcm(a, b); x, y = L // a, L // b; kal = L - g * (x + y)
    if kal <= 0 or kal % y: return None
    d = kal // y
    return f"Bir işi A işçisi {a} günde, B işçisi {b} günde bitiriyor. İkisi {g} gün birlikte çalıştıktan sonra A ayrılıyor.\nKalan işi B kaç günde bitirir?", d, _y(d, b - g, d + 5, d + 6), f"İş {L} birim olsun; A günde {x}, B günde {y} birim yapar. {g} günde {g * (x + y)} birim biter, kalan {kal} birim {kal} / {y} = {d} gün sürer."


def karisim(r):
    p, q = r.choice([(30, 20), (40, 25), (50, 20), (60, 40), (24, 16), (45, 30), (20, 15), (50, 30)]); m = r.randint(2, 12) * 10; s = F(m * p, q) - m
    if s.denominator != 1: return None
    s = int(s)
    return f"Tuz oranı %{p} olan {m} litre tuzlu suya kaç litre saf su eklenirse karışımın tuz oranı %{q} olur?", s, [m, s + 5, s + 10, s * 2 if s * 2 != m else s + 15, max(1, s - 5), s + 20], f"Tuz değişmez: {m} × {p} = (m + su) × {q}. Toplam {m + s} litre; eklenen su {s} litre.".replace("(m + su)", f"({m} + x)")


def kume(r):
    n = r.randint(5, 8); h = [chr(97 + i) for i in range(n)]; d = 2 ** (n - 2)
    if r.random() < .5: return f"A = {{{', '.join(h)}}} kümesinin alt kümelerinin kaç tanesinde a elemanı bulunur, b elemanı bulunmaz?", d, [2 ** (n - 1), 2 ** n, d - 1, 2 ** (n - 3), d + 2], f"a kesin var, b kesin yok. Geri kalan {n - 2} eleman serbest: 2{u(n - 2)} = {d}."
    d = 2 ** n - 2 ** (n - 2); return f"A = {{{', '.join(h)}}} kümesinin alt kümelerinin kaç tanesinde a veya b elemanlarından en az biri bulunur?", d, [2 ** (n - 1), 2 ** (n - 2), 2 ** n, 2 ** n - 2, d - 4], f"Tümünden ikisinin de bulunmadıkları çıkarılır: {2 ** n} - {2 ** (n - 2)} = {d}."


def fonk(r):
    a, b = r.choice([2, 3, 4, 5, -2, -3]), r.randint(-6, 9); p, q, s = r.sample(range(1, 9), 3); f = lambda x: a * x + b
    return f"f doğrusal bir fonksiyondur.\nf({p}) = {f(p)} ve f({q}) = {f(q)}\nolduğuna göre f({s}) kaçtır?", f(s), _y(f(s), f(s) + a, f(s) - a, f(p) + f(q)), f"Eğim ({f(q)} - ({f(p)})) / ({q} - {p}) = {a}. f(x) = {a}x + ({b}), f({s}) = {f(s)}."


def perm(r):
    e, k = r.randint(3, 6), r.randint(2, 5); n = r.choice([2, 3]); t = math.comb(e + k, n); h = math.comb(e, n); d = t - h
    return f"{e} erkek ve {k} kadın arasından, içinde en az bir kadın bulunan {n} kişilik bir ekip kaç farklı biçimde seçilir?", d, [t, h, math.comb(k, n) if math.comb(k, n) != d else d + 7, d + k, d - 1, d + 5], f"Tüm seçimlerden yalnız erkekler çıkarılır: C({e + k}, {n}) - C({e}, {n}) = {t} - {h} = {d}."


def olasilik(r):
    t = r.randrange(3)
    if t == 0:
        s = r.choice([4, 5, 6, 8, 9, 10]); n = sum(1 for a in range(1, 7) for b in range(1, 7) if a + b == s); d = F(n, 36)
        return f"İki zar birlikte atılıyor. Üst yüze gelen sayıların toplamının {s} olma olasılığı kaçtır?", yaz(d), [yaz(F(n + 1, 36)), yaz(F(1, 11)), yaz(F(n, 12)), yaz(F(n + 2, 36)), yaz(F(1, s))], f"36 durumdan {n} tanesinde toplam {s}: {yaz(d)}."
    if t == 1:
        n = r.choice([3, 4, 5]); return f"Bir madeni para {n} kez atılıyor. En az bir kez yazı gelme olasılığı kaçtır?", yaz(1 - F(1, 2 ** n)), [yaz(F(1, 2 ** n)), yaz(F(1, n)), yaz(F(n, 2 ** n)), yaz(F(1, 2)), yaz(1 - F(1, 2 ** (n - 1)))], f"Hiç yazı gelmeme olasılığı 1/{2 ** n}. 1 - 1/{2 ** n} = {yaz(1 - F(1, 2 ** n))}."
    a, b = r.randint(3, 6), r.randint(2, 5); n = a + b; d = F(2 * a * b, n * (n - 1))
    return f"Bir kutuda {a} sağlam, {b} bozuk ampul vardır. Aynı anda rastgele alınan iki ampulden birinin sağlam, birinin bozuk olma olasılığı kaçtır?", yaz(d), [yaz(F(a * b, n * (n - 1))), yaz(F(2 * a * b, n * n)), yaz(1 - d), yaz(F(a, n)), yaz(F(b, n))], f"{a} × {b} = {a * b} uygun seçim, C({n}, 2) = {n * (n - 1) // 2} seçim: {yaz(d)}."


def veri(r):
    m, n, a, b = r.choice([20, 24, 30, 15]), r.choice([10, 16, 30, 25]), r.randint(50, 80), r.randint(55, 90); o = F(m * a + n * b, m + n)
    if a == b or o.denominator != 1 or m == n: return None
    return f"{m} kişilik bir sınıfın not ortalaması {a}, {n} kişilik başka bir sınıfın not ortalaması {b}'dir. İki sınıfın birlikte ortalaması kaçtır?".replace("'dir.", " olarak bulunuyor."), int(o), _y(int(o), (a + b) // 2), f"Toplam puan {m * a} + {n * b} = {m * a + n * b}; {m + n} kişiye bölünür: {int(o)}."


def mod(r):
    p, q, k = r.randint(2, 4), r.randint(1, 3), r.randint(1, 5); f = lambda a, b: p * a - q * b + k; a, b, c = [r.randint(1, 6) for _ in range(3)]; i = f(a, b); d = f(i, c); t = f(a, f(b, c)); qq = "" if q == 1 else q
    return f"Gerçek sayılarda a ★ b = {p}a - {qq}b + {k} işlemi tanımlanıyor.\nBuna göre ({a} ★ {b}) ★ {c} kaçtır?", d, _y(d, t, i), f"{a} ★ {b} = {i}. {i} ★ {c} = {p} × {i} - {q * c} + {k} = {d}."


def grafik(r):
    y = r.sample([10, 15, 20, 25, 30, 35, 40], 3); 
    if sum(y) >= 95: return None
    y.append(100 - sum(y)); t = r.choice([400, 600, 800, 1200, 2000]); i, j = 0, 1
    if y[i] < y[j]: y[i], y[j] = y[j], y[i]
    d = t * (y[0] - y[1]) // 100
    if y[0] == y[1]: return None
    return f"Bir çiftlikte üretilen ürünlerin ağırlıkça dağılımı şöyledir: buğday %{y[0]}, arpa %{y[1]}, mısır %{y[2]}, mercimek %{y[3]}.\nToplam üretim {t} ton olduğuna göre buğday üretimi arpa üretiminden kaç ton fazladır?", d, [t * y[0] // 100, t * y[1] // 100 if t * y[1] // 100 != d else d + 60, y[0] - y[1], d + t // 100 * 5, d + t // 100 * 2], f"Fark %{y[0] - y[1]}; {t} × {y[0] - y[1]} / 100 = {d} ton."


def mantik(r):
    if r.random() < .5:
        a, x, b, y = r.randint(1, 6), r.randint(2, 5), r.randint(20, 40), r.randint(2, 4); l = [a, b, a + x, b - y, a + 2 * x, b - 2 * y, a + 3 * x]; d = b - 3 * y
        return f"{', '.join(map(str, l))}, ?\nDizisinde soru işareti yerine hangi sayı gelmelidir?", d, _y(d, a + 4 * x, d - y), f"İki dizi iç içedir. Tek sıradakiler {x} artar, çift sıradakiler {y} azalır: {b}, {b - y}, {b - 2 * y}, {d}."
    a, b, c = r.sample(range(2, 10), 3); 
    return f"▲ + ■ = {a + b}\n■ + ● = {b + c}\n▲ + ● = {a + c}\nolduğuna göre ■ kaçtır?", b, _y(b, a, c, a + b + c), f"Üçü toplanır: 2(▲ + ■ + ●) = {2 * (a + b + c)}, toplam {a + b + c}. ■ = {a + b + c} - {a + c} = {b}."


def ucgen(r):
    if r.random() < .5:
        p, q, k = r.randint(2, 5), r.randint(1, 5), r.randint(2, 6); de, bc = p * k, (p + q) * k
        return f"ABC üçgeninde D noktası AB, E noktası AC kenarı üzerindedir ve DE ile BC paraleldir.\n|AD| = {p} cm, |DB| = {q} cm, |DE| = {de} cm\nolduğuna göre |BC| kaç cm'dir?", bc, _y(bc, de + q, q * k, bc + k), f"Benzerlik oranı {p}/{p + q}. |BC| = {de} × {p + q} / {p} = {bc}."
    t, h, y = [k * z for k in [r.randint(1, 4)] for z in r.choice([(6, 4, 5), (10, 12, 13), (8, 3, 5), (16, 15, 17)])]; d = t * h // 2
    return f"Eşit kenarları {y} cm, tabanı {t} cm olan ikizkenar üçgenin alanı kaç santimetrekaredir?", d, [t * h, d + t, t * y // 2 if t * y // 2 != d else d + 4, d + h, d - h if d - h > 0 else d + 2 * h], f"Yükseklik tabanı ortalar: {y}² - {t // 2}² = {h}². Alan {t} × {h} / 2 = {d}."


def dortgen(r):
    if r.random() < .5:
        a, c, h = r.randint(4, 10), r.randint(12, 20), r.randint(3, 9); d = F((a + c) * h, 2)
        if d.denominator != 1: return None
        d = int(d); return f"Paralel kenarları {a} cm ve {c} cm, yüksekliği {h} cm olan yamuğun alanı kaç santimetrekaredir?", d, [(a + c) * h, a * h if a * h != d else d + 3, d + h, d - h, c * h], f"({a} + {c}) × {h} / 2 = {d}."
    a, b, y = r.randint(10, 30), r.randint(8, 20), r.randint(1, 3); d = (a + 2 * y) * (b + 2 * y) - a * b
    return f"Kenarları {a} m ve {b} m olan dikdörtgen biçimindeki bahçenin çevresine, dıştan {y} m genişliğinde bir yol yapılıyor. Yolun alanı kaç metrekaredir?", d, [2 * y * (a + b), (a + y) * (b + y) - a * b, d + 4 * y, d - 2 * y, d + 10], f"Dıştaki dikdörtgen {a + 2 * y} × {b + 2 * y} = {(a + 2 * y) * (b + 2 * y)}. Bahçe {a * b} çıkarılır: {d}."


def cember(r):
    if r.random() < .5:
        k = r.randint(2, 7); b = k + r.randint(1, 5); d = b * b - k * k; return f"Aynı merkezli iki çemberin yarıçapları {k} cm ve {b} cm'dir. Aralarında kalan halkanın alanı kaç santimetrekaredir?".replace("'dir.", " uzunluğundadır."), f"{d}π", [f"{(b - k) ** 2}π", f"{b * b}π", f"{d + 2}π", f"{2 * (b - k) if 2 * (b - k) not in (d, d + 2, (b - k) ** 2) else d + 9}π", f"{d + 5}π"], f"π × ({b}² - {k}²) = {d}π."
    a = r.randint(20, 80); return f"O merkezli çemberde A, B ve C noktaları çember üzerindedir. AB yayını gören ACB çevre açısı {a} derece olduğuna göre AOB merkez açısı kaç derecedir?", 2 * a, [a, 180 - a if 180 - a != 2 * a else a + 5, 90 - a if 90 - a > 0 else a + 90, 2 * a + 10, 2 * a - 10], f"Aynı yayı gören merkez açı, çevre açının iki katıdır: {2 * a}."


def kati(r):
    if r.random() < .5:
        n = r.randint(3, 7); t = r.choice([(12 * (n - 2), "iki"), (6 * (n - 2) ** 2, "bir")]); hepsi = [8, 12 * (n - 2), 6 * (n - 2) ** 2, (n - 2) ** 3]
        return f"Bütün yüzleri boyanan bir küp, bir ayrıtı {n} eş parçaya ayrılacak biçimde birim küplere bölünüyor. Yalnız {t[1]} yüzü boyalı kaç birim küp vardır?", t[0], _y(t[0], *hepsi), f"{'Ayrıtlarda köşeler dışında ' + str(n - 2) + ' küp vardır: 12 × ' + str(n - 2) if t[1] == 'iki' else 'Her yüzde ' + str(n - 2) + ' × ' + str(n - 2) + ' küp vardır: 6 × ' + str((n - 2) ** 2)} = {t[0]}."
    a, b, h = r.choice([4, 5, 6, 8, 10]), r.choice([5, 6, 9, 10, 12]), r.randint(1, 4); d = a * b * h
    return f"Taban kenarları {a} cm ve {b} cm olan, içinde su bulunan dikdörtgenler prizması biçimindeki kaba bir taş tamamen batırılınca su {h} cm yükseliyor. Taşın hacmi kaç santimetreküptür?", d, [a * b, d + a, d + b, (a + b) * h if (a + b) * h != d else d + 8, 2 * d], f"Taşın hacmi, yükselen suyun hacmidir: {a} × {b} × {h} = {d}."


def analitik(r):
    if r.random() < .5:
        a, b = r.randint(2, 6), r.randint(2, 7); p, q = r.choice([(1, 1), (2, 1), (1, 2)]); x, y = b * p, a * q
        d = F(x * y, 2)
        if d.denominator != 1 or a == b: return None
        c = a * x; bb = F(c, y)
        if bb.denominator != 1: return None
        return f"{a}x + {int(bb)}y = {c} doğrusunun eksenlerle oluşturduğu üçgenin alanı kaç birimkaredir?", int(d), _y(int(d), 2 * int(d), x + y), f"y = 0 için x = {x}, x = 0 için y = {y}. Alan {x} × {y} / 2 = {int(d)}."
    m, n = r.randint(2, 6), r.randint(1, 9); return f"y = {m}x + {n} doğrusuna dik olan bir doğrunun eğimi kaçtır?", f"-1/{m}", [str(m), str(-m), f"1/{m}", str(n) if n not in (m,) else str(n + 4), f"-1/{n + m}"], f"Dik doğruların eğimleri çarpımı -1'dir: {m} × (-1/{m}) = -1."


URETECLER2 = {
    M + "Temel Kavramlar": temel, M + "Sayı Basamakları": basamak, M + "Bölme ve Bölünebilme": bolme, M + "EBOB-EKOK": ebob,
    M + "Rasyonel Sayılar": rasyonel, M + "Basit Eşitsizlikler": esitsizlik, M + "Mutlak Değer": mutlak, M + "Üslü Sayılar": uslu,
    M + "Köklü Sayılar": koklu, M + "Çarpanlara Ayırma": carpan, M + "Oran-Orantı": oran, M + "Denklem Çözme": denklem,
    M + "Sayı-Kesir Problemleri": kesir, M + "Yaş Problemleri": yas, M + "Yüzde-Kâr-Zarar": yuzde, M + "Hareket Problemleri": hareket,
    M + "İşçi-Havuz Problemleri": isci, M + "Karışım Problemleri": karisim, M + "Kümeler": kume, M + "Fonksiyonlar": fonk,
    M + "Permütasyon-Kombinasyon": perm, M + "Olasılık": olasilik, M + "Veri-İstatistik": veri, M + "İşlem ve Modüler Aritmetik": mod,
    M + "Tablo-Grafik Yorumlama": grafik, M + "Sayısal Mantık": mantik, G + "Açılar ve Üçgenler": ucgen,
    G + "Dörtgenler ve Çokgenler": dortgen, G + "Çember ve Daire": cember, G + "Katı Cisimler": kati, G + "Analitik": analitik,
}
ADET2 = {M + "İşçi-Havuz Problemleri": 6}

if __name__ == "__main__":
    import uretec
    for k in URETECLER2:
        l = uretec.uret(k, ADET2.get(k, 8), URETECLER2)
        for s, d, c, a in l[:2]:
            print(k.split(": ")[1], "»", s.replace("\n", " / "), "=>", d, c, "|", a)
