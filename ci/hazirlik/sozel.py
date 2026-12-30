# -*- coding: utf-8 -*-
"""ALES sözel soruları (özgün). Doğru seçenek ilk yazılır, üretici karıştırır.
'I'..'V' gibi sıralı seçeneklerde (sirali, indeks) kullanılır."""
from itertools import permutations

T = "Türkçe: "
R = ["I", "II", "III", "IV", "V"]


def tek(cozumler, ifade):
    """Bütün çözümlerde doğru mu?"""
    return bool(cozumler) and all(ifade(c) for c in cozumler)


# Sözel mantık: 5 kişi, pazartesi-cuma birer görüşme
_k = ["Ali", "Banu", "Cem", "Derya", "Ekin"]
_c1 = [dict(zip(_k, p)) for p in permutations(range(5))]
_c1 = [c for c in _c1 if c["Banu"] == 2 and c["Ali"] < c["Banu"] and c["Derya"] == c["Cem"]+1]
assert all(c["Cem"] == 3 and c["Derya"] == 4 for c in _c1) and len(_c1) == 2

# Sözel mantık: 4 ürün, 4 tarla
_u = ["buğday", "mısır", "ayçiçeği", "pancar"]
_c2 = [dict(zip(_u, p)) for p in permutations(range(1, 5))]
_c2 = [c for c in _c2 if c["mısır"] not in (1, 4) and c["pancar"] == 4 and abs(c["buğday"]-c["mısır"]) == 1 and c["ayçiçeği"] != 1]
assert all(c["buğday"] == 1 or c["ayçiçeği"] in (2, 3) for c in _c2)
assert tek(_c2, lambda c: c["buğday"] == 1), _c2

# Sözel mantık: 5 kitap üst üste
_b = ["K", "L", "M", "N", "P"]
_c3 = [dict(zip(_b, p)) for p in permutations(range(1, 6))]  # 1 en alt
_c3 = [c for c in _c3 if c["K"] == 1 and c["M"] == c["L"]+1 and c["N"] == 5]
assert len(_c3) == 2 and not tek(_c3, lambda c: c["P"] == 2)
assert tek(_c3, lambda c: c["L"] < c["N"]) and not any(c["M"] == 2 for c in _c3)

S = [
 (T+"Sözcükte Anlam", "\"Yazar, son romanında kalabalık bir ailenin hikâyesini anlatırken ayrıntılara boğulmadan ilerliyor.\"\nBu cümledeki \"ayrıntılara boğulmadan\" sözüyle anlatılmak istenen aşağıdakilerden hangisidir?",
  ["Gereksiz bilgilerle anlatımı ağırlaştırmadan", "Olayları oluş sırasına göre vererek", "Kişilerin iç dünyasına girmeden", "Okurun merakını sürekli canlı tutarak", "Karmaşık bir dil kullanarak"],
  "\"Ayrıntılara boğulmak\", gereğinden fazla ayrıntı vererek anlatımı ağırlaştırmaktır."),
 (T+"Sözcükte Anlam", "Aşağıdaki cümlelerin hangisinde \"açık\" sözcüğü \"anlaşılır, belirgin\" anlamında kullanılmıştır?",
  ["Raporun sonuç bölümü o kadar açık ki ek bir yoruma gerek kalmıyor.", "Açık renkler dar odaları daha geniş gösterir.", "Müze pazartesi dışında her gün açıktır.", "Bütçedeki açık bu yıl da kapatılamadı.", "Gemi iki gündür açık denizde yol alıyor."],
  "İlk cümlede \"açık\", kolay anlaşılan demektir; ötekilerde renk, çalışır durumda olma, eksiklik ve kıyıdan uzaklık anlamları vardır."),
 (T+"Cümlede Anlam", "\"Bu yöntem, deneyimli kullanıcılar için zaman kazandırırken yeni başlayanlarda sık sık hataya yol açıyor.\"\nBu cümleden kesin olarak çıkarılabilecek yargı aşağıdakilerden hangisidir?",
  ["Yöntemin sonucu, kullananın deneyimine göre değişmektedir.", "Yöntem yeni geliştirilmiştir.", "Yeni başlayanlar yöntemi hiç kullanmamalıdır.", "Deneyimli kullanıcılar hata yapmaz.", "Yöntem öteki yöntemlerden daha hızlıdır."],
  "Cümle, aynı yöntemin deneyimliler ile yeni başlayanlarda farklı sonuç verdiğini söyler; ötekiler cümlede yoktur."),
 (T+"Cümlede Anlam", "Aşağıdaki cümlelerin hangisinde neden-sonuç ilişkisi vardır?",
  ["İlkbahar yağışları yetersiz kaldığından bu yıl verim düştü.", "Verimi artırmak için toprak tahlili yaptırdılar.", "Yağmur yağarsa sulamaya ara vereceğiz.", "Tohum ne kadar iyiyse ürün de o kadar iyidir.", "Hasat bitince tarlayı sürecekler."],
  "\"Yetersiz kaldığından\" sözü verimdeki düşüşün nedenini bildirir. Öteki cümlelerde amaç, koşul, karşılaştırma ve zaman ilişkisi vardır."),
 (T+"Cümle Tamamlama", "\"Bilimsel bir buluşun değeri yalnızca ortaya koyduğu yeni bilgiyle ölçülmez; ----.\"\nBu cümle düşüncenin akışına göre aşağıdakilerden hangisiyle tamamlanmalıdır?",
  ["başka araştırmalara açtığı yol da en az o kadar önemlidir", "bu bilginin doğruluğu tartışılmaz", "bilim insanları bu yüzden çok çalışmalıdır", "buluşların çoğu rastlantı sonucudur", "yeni bilgi her zaman eskisinden değerlidir"],
  "\"Yalnızca ... ölçülmez\" sözü ikinci bir ölçüt bekletir; bu ölçütü başka araştırmalara yol açması verir."),
 (T+"Cümle Tamamlama", "\"Kent müzeleri, ---- eşyaları sergilemekle yetinmez; ziyaretçinin kendi yaşamıyla ---- kurmasını da ister.\"\nBu cümlede boş bırakılan yerlere sırasıyla aşağıdakilerden hangisi getirilmelidir?",
  ["geçmişe ait - bağ", "değersiz - ortaklık", "yabancı - üstünlük", "büyük - denge", "kayıp - engel"],
  "Müze geçmişe ait eşyaları sergiler; ziyaretçinin bunlarla bağ kurması beklenir."),
 (T+"Anlatım Akışı ve Cümle Sıralama", "I. Bu sayede toprağın nemi uzun süre korunur.\nII. Anız, hasattan sonra tarlada kalan sap ve köklerdir.\nIII. Oysa yakıldığında yalnızca nem değil, toprağın canlıları da yok olur.\nIV. Yakılmayıp toprağa karıştırıldığında yüzeyi örter ve buharlaşmayı azaltır.\nNumaralanmış cümlelerle anlamlı bir paragraf oluşturulduğunda sıralama nasıl olur?",
  ["II - IV - I - III", "II - I - IV - III", "IV - II - I - III", "II - III - I - IV", "I - II - IV - III"],
  "Önce anız tanımlanır (II), yakılmadığındaki etkisi (IV) ve sonucu (I) verilir, ardından \"oysa\" ile karşıt durum (III) gelir."),
 (T+"Anlatım Akışı ve Cümle Sıralama", "(I) Zeytin ağacı kuraklığa dayanıklıdır. (II) Kökleri geniş bir alana yayılarak az suyu bile değerlendirir. (III) Yapraklarının mumsu yüzeyi de su kaybını azaltır. (IV) Zeytinyağı, soğuk sıkım yöntemiyle elde edildiğinde aromasını korur. (V) Bu özellikleri sayesinde ağaç, yazı kurak geçen bölgelerde yetişebilir.\nBu parçadaki numaralanmış cümlelerden hangisi düşüncenin akışını bozmaktadır?",
  (R, 3), "Parça ağacın kuraklığa dayanıklılığını anlatır; IV. cümle zeytinyağının elde edilişine geçer."),
 (T+"Paragrafta Ana Düşünce", "Eleştirmen, bir yapıtı beğenip beğenmediğini söylemekle görevini tamamlamış olmaz. Okur, onun yargısından çok, bu yargıya nasıl ulaştığını bilmek ister. Gerekçesi gösterilmeyen övgü de yergi de okura bir şey kazandırmaz.\nBu parçada asıl anlatılmak istenen aşağıdakilerden hangisidir?",
  ["Eleştiri, yargısını gerekçeleriyle ortaya koymalıdır.", "Eleştirmen yapıtları övmekten kaçınmalıdır.", "Okurlar eleştiri yazılarını okumamaktadır.", "Her okur kendi yargısını kendisi vermelidir.", "Eleştirmenler yapıtları nesnel değerlendiremez."],
  "Parça, eleştiride asıl önemli olanın yargının gerekçesi olduğunu vurgular."),
 (T+"Paragrafta Ana Düşünce", "Yeni bir dil öğrenen kişi, başlangıçta yanlış yapmaktan çekindiği için susmayı seçer. Oysa dil, kurallar ezberlenince değil, yanlış yapa yapa kullanılınca yerleşir. Konuşmaya cesaret eden, kısa sürede kendini düzeltmeyi de öğrenir.\nBu parçadan çıkarılabilecek en kapsamlı yargı aşağıdakilerden hangisidir?",
  ["Dil, yanlış yapma korkusu aşılıp kullanıldıkça öğrenilir.", "Dil kuralları öğrenilmeden konuşulmamalıdır.", "Yetişkinler çocuklardan daha zor dil öğrenir.", "Yanlış yapan kişi dil öğrenmekte yeteneksizdir.", "Dil öğrenmenin en kısa yolu yurt dışında yaşamaktır."],
  "Parça, dilin hata yapmayı göze alıp kullanarak öğrenildiğini savunur."),
 (T+"Paragrafta Yardımcı Düşünce", "Kerpiç, toprağın saman ve suyla karılıp güneşte kurutulmasıyla elde edilir. Yazın serin, kışın ılık tutması ve kolay bulunması nedeniyle Anadolu'da yüzyıllarca kullanılmıştır. Ne var ki suya karşı dayanıksızdır; saçaksız bırakılan duvarlar birkaç kışta aşınır.\nBu parçada kerpiçle ilgili olarak aşağıdakilerden hangisine değinilmemiştir?",
  ["Maliyetinin tuğlaya göre düşük olduğuna", "Nasıl yapıldığına", "Isı yalıtımı sağladığına", "Uzun süre kullanıldığına", "Zayıf bir yönünün bulunduğuna"],
  "Parçada tuğla ile maliyet karşılaştırması yoktur; kolay bulunması ayrı bir bilgidir."),
 (T+"Paragrafta Yardımcı Düşünce", "Arılar yalnızca bal üretmez; tozlaşma yoluyla pek çok bitkinin meyve vermesini de sağlar. Araştırmalar, kovanların yakınındaki bahçelerde verimin belirgin biçimde arttığını gösteriyor. Bu yüzden kimi üreticiler çiçeklenme döneminde bahçelerine kovan kiralıyor.\nBu parçaya göre üreticilerin kovan kiralamasının nedeni aşağıdakilerden hangisidir?",
  ["Ürün verimini artırmak istemeleri", "Bal satışından gelir elde etmek istemeleri", "Arıların zararlı böcekleri yemesi", "Çiçeklenme süresini uzatmak istemeleri", "Araştırmalara katkı sağlamak istemeleri"],
  "\"Bu yüzden\" sözü, önceki cümledeki verim artışına bağlanır."),
 (T+"Uzun Paragraf Soruları", "Bir haritaya bakan kişi çoğu zaman gerçeğin küçültülmüş bir kopyasını gördüğünü sanır. Oysa her harita bir seçimin ürünüdür: Haritacı neyi göstereceğine, neyi dışarıda bırakacağına karar verir. Yol haritasında tarlalar, toprak haritasında yollar silikleşir. Bu bir eksiklik değil, amacın gereğidir. Haritayı doğru okumak, çizilenler kadar çizilmeyenlerin de farkında olmayı gerektirir.\nBu parçada haritalarla ilgili olarak asıl vurgulanan aşağıdakilerden hangisidir?",
  ["Amaca göre yapılmış seçimleri yansıttıkları", "Zamanla gerçeğe daha çok yaklaştıkları", "Eksik bilgiler içerdikleri için güvenilmez oldukları", "Uzman olmayanlarca okunamadıkları", "Yalnızca yolları göstermek için çizildikleri"],
  "Parça, haritanın amaca göre yapılan bir seçim olduğunu ve bunun eksiklik sayılmaması gerektiğini söyler."),
 (T+"Sözel Mantık", "Ali, Banu, Cem, Derya ve Ekin; pazartesiden cumaya kadar her gün biri olmak üzere görüşmeye çağrılmıştır.\n• Banu çarşamba günü görüşmüştür.\n• Ali, Banu'dan önce görüşmüştür.\n• Derya, Cem'den bir gün sonra görüşmüştür.\nBuna göre cuma günü görüşen kişi kimdir?",
  ["Derya", "Ali", "Cem", "Ekin", "Bu bilgilerle belirlenemez"],
  "Çarşamba dolu olduğundan ardışık iki gün ya pazartesi-salı ya perşembe-cumadır. Ali çarşambadan önce olmalı; bu yüzden Cem perşembe, Derya cuma görüşür."),
 (T+"Sözel Mantık", "Yan yana 1, 2, 3 ve 4 numaralı tarlalara buğday, mısır, ayçiçeği ve pancar ekilmiştir. Her tarlada tek ürün vardır.\n• Pancar 4 numaralı tarladadır.\n• Mısır, uçlardaki tarlalarda değildir.\n• Buğday ile mısır yan yanadır.\n• Ayçiçeği 1 numaralı tarlada değildir.\nBuna göre 1 numaralı tarlada hangi ürün vardır?",
  ["Buğday", "Mısır", "Ayçiçeği", "Pancar", "Bu bilgilerle belirlenemez"],
  "1 numarada mısır (uç), ayçiçeği (verilen) ve pancar (4 numarada) olamaz; geriye buğday kalır."),
 (T+"Sözel Mantık", "K, L, M, N ve P kitapları üst üste konmuştur.\n• K en alttadır.\n• M, L'nin hemen üstündedir.\n• N en üsttedir.\nBuna göre aşağıdakilerden hangisi kesinlikle doğrudur?",
  ["L, N'nin altındadır.", "P, K'nin hemen üstündedir.", "M, N'nin hemen altındadır.", "P, L'nin üstündedir.", "L, K'nin hemen üstündedir."],
  "N en üstte olduğundan L her durumda N'nin altındadır. Ötekiler P'nin yerine göre değişir."),
]
