# Timur Satrancı (Tamerlane Chess) — Kesin Kurallar ve Referans Testler

## 2. Oyun kuralları (kesin)

Kaynaklarda açık olmayan yerler bu uygulama için karara bağlandı ve **[karar]** ile işaretlendi. Uygulamadaki Kurallar ekranında bu maddelerin yanında "Bu uygulamanın yorumu" notu görünsün.

### 2.1 Tahta
- 11 sütun (`a`-`k`) × 10 yatay (`1`-`10`) = 110 kare, artı 2 Hisar = 112 kare.
- Beyaz 1. yatay tarafındadır ve oyuna başlar **[karar]**.
- `wc` (kodda `citadelWhite`): Beyaz'ın Hisarı, k2'nin sağında. Komşuları yalnızca k1, k2, k3.
- `bc` (kodda `citadelBlack`): Siyah'ın Hisarı, a9'un solunda. Komşuları yalnızca a8, a9, a10.
- Hisarlar yalnızca şah soyu taşlar içindir (2.6 ve 2.8). Diğer taşlar Hisar'a giremez, içinden geçemez, orayı tehdit edemez.

### 2.2 Taşlar
Rok, geçerken alma ve piyonun ilk hamlede 2 kare gitmesi yoktur. Piyon dışında her taş gittiği gibi alır.

| Kod | Taş | Hareket |
|---|---|---|
| `K` | Şah | Her yöne 1 kare |
| `P` | Şehzade | Şah gibi |
| `A` | Yapma Şah (Şah-ı Masnu) | Şah gibi |
| `G` | Ferz | Çapraz 1 kare |
| `V` | Vezir | Yatay veya dikey 1 kare |
| `R` | Kale | Yatay veya dikey istediği kadar, taş atlayamaz |
| `N` | At | 2+1 L, taşların üzerinden atlar |
| `T` | Öncü (Talia) | Çapraz istediği kadar ama en az 2 kare. İlk çapraz kare boş olmalıdır ve orada duramaz. Taş atlayamaz. |
| `Z` | Zürafa | Aşağıda |
| `E` | Fil | Çapraz tam 2 kare, aradaki taşın üzerinden atlar |
| `C` | Deve | 3+1 L, taşların üzerinden atlar |
| `W` | Mancınık (Debbabe) | Yatay veya dikey tam 2 kare, aradaki taşın üzerinden atlar |

**Zürafa:** Önce 1 kare çapraz (dx, dy), sonra dışa doğru düz devam eder: ya (dx, 0) ya (0, dy) yönünde en az 3 kare. Varış farkı (dx·(1+n), dy) veya (dx, dy·(1+n)), n ≥ 3. Çapraz kare dahil, varıştan önceki bütün kareler boş olmalıdır.

### 2.3 Başlangıç dizilimi
Küçük harf Siyah, büyük harf Beyaz, `'` işareti piyondur (`'R` = Kale Piyonu, `'X` = Piyonların Piyonu).

```
          a  b  c  d  e  f  g  h  i  j  k
    10    e  .  c  .  w  .  w  .  c  .  e
bc   9    r  n  t  z  v  k  g  z  t  n  r
     8   'r 'n 't 'z 'v 'k 'g 'e 'c 'w 'x
   7-4    boş
     3   'X 'W 'C 'E 'G 'K 'V 'Z 'T 'N 'R
     2    R  N  T  Z  G  K  V  Z  T  N  R    wc
     1    E  .  C  .  W  .  W  .  C  .  E
```

- Beyaz: Ferz **e2**, Şah **f2**, Vezir **g2**. Siyah: Vezir **e9**, Şah **f9**, Ferz **g9**.
- Siyah'ın dizilimi Beyaz'ınkinin **180° döndürülmüş** halidir, ayna görüntüsü değildir. Her oyuncunun Veziri, kendi bakışına göre Şah'ının sağındadır.
- Her taraf 28 taşla başlar.

### 2.4 Piyonlar
- 1 kare düz ileri yürür (kare boşsa), 1 kare çapraz ileri alır.
- Son yatay Beyaz için 10, Siyah için 1'dir. Oraya yürüyerek veya alarak varan piyon aynı hamlede, seçim sorulmadan kendi taşına dönüşür.
- `'K` (Şah Piyonu) **Şehzade** olur. `'X` için 2.5 geçerlidir. Diğer dokuz piyon kendi adındaki taşa dönüşür.

### 2.5 Piyonların Piyonu (`'X`)
Her tarafın bir tane vardır. Son yataya kaç kez vardığı sayılır (0-3).

1. **Birinci varış:** Son yatayda "bekleyen piyon" olur. Hareket edemez, hiçbir kareyi tehdit etmez, alınamaz, ama bulunduğu kareyi kapatır. Sahibi sonraki bir turunda normal hamle yerine onu **yerleştirebilir**. Yerleştirme isteğe bağlıdır ve bir hamle sayılır **[karar]**. Hedef kare şu üç koşulu birden sağlamalıdır:
   - Hisar veya kendi son yatayı değildir.
   - Boştur ya da üzerinde şah soyu olmayan bir taş vardır (kendi veya rakip). O taş tahtadan kalkar. Rakibin bekleyen piyonunun üzerine konamaz.
   - Piyon oradayken iki çapraz ileri karesinde ya **iki** rakip taş vardır (çatal) ya da **tek** rakip taş vardır ve o taş kaçamaz. "Kaçamaz" şu demektir **[karar]**: yerleştirmeden sonra o taşın kendi hareketiyle yapabileceği hiçbir yasal hamle yoktur (şah soyu için Hisar hamleleri dahil, Şah Değişimi hariç).

   Yerleştirilen piyon bundan sonra normal piyon gibi oynar.
2. **İkinci varış:** Aynı hamle içinde Şah Piyonu'nun başlangıç karesine taşınır (Beyaz **f3**, Siyah **f8**). O kare doluysa üzerindeki taş, kendi taşı bile olsa, kalkar. Üzerinde şah soyu bir taş varsa bu hamle yasal değildir **[karar]**.
3. **Üçüncü varış:** Vardığı karede **Yapma Şah** olur.

### 2.6 Şah soyu ve şah çekme
Şah soyu taşlar: Şah, Şehzade, Yapma Şah. Rütbe sırası da budur.

- Bir tarafın **iki veya üç** şah soyu taşı varsa şah çekme kuralı o taraf için işlemez. Bu taşları tehdit altında bırakabilir; rakip onları sıradan taş gibi alır ve oyun sürer.
- **Tek** şah soyu taşı kaldığında, türü ne olursa olsun, o taş "Şah" sayılır: sahibinin hamlesinden sonra tehdit altında kalamaz; şah, mat ve pat ona göre hesaplanır. Tek kalan şah soyu taş hiçbir zaman alınmaz.
- Yasallık hamleden **sonraki** duruma göre denetlenir. Örneğin şah çekilmişken Şah Piyonu'nu terfi ettirip Şehzade çıkarmak yasaldır, çünkü artık iki şah soyu taş vardır **[karar]**.
- Hisar'da duran taş alınamaz ve tehdit altında sayılmaz (kaynaklar bunu Yapma Şah için söyler; Şehzade'ye de uygulamak **[karar]**). Kendisi ise Hisar'ın üç komşu karesini Şah gibi tehdit eder ve o karelere çıkabilir.

### 2.7 Şah Değişimi (ayarlardan kapatılabilir, varsayılan açık)
- Oyuncu başına oyun boyunca 1 kez. Tek kalan şah soyu taş, kendi taşlarından biriyle yer değiştirir. Bir hamle sayılır.
- Yalnızca şah çekilmişken **veya** başka yasal hamle yokken (pattan kurtulmak için) kullanılabilir. Şah o sırada Hisar'da olmamalıdır.
- Bekleyen piyon dışında, piyonlar dahil her taşla yapılabilir. Bir piyon bu yolla kendi son yatayına konamaz **[karar]**.
- Değişimden sonra Şah tehdit altında olamaz.
- Mat veya pat ilan etmeden önce Şah Değişimi hamlelerini de dene.

### 2.8 Hisar
- **Rakip Hisar:** Yalnızca o tarafın tahtadaki en yüksek rütbeli şah soyu taşı, komşu kareden bir adımla ve Hisar boşken girebilir.
  - Başka şah soyu taşı yoksa oyun o anda **berabere** biter.
  - Varsa oyuncu seçer: beraberlik ya da **Hisar takası**. Takasta giren taş, seçilen diğer şah soyu taşın karesine geçer, o taş Hisar'a yerleşir ve oyun sürer. Oyuncu başına 1 kez yapılabilir. Takas edilecek taş bir Hisar'da olmamalıdır.
- **Kendi Hisarı:** Yalnızca Yapma Şah girebilir (boşsa). Orada durduğu sürece rakip Şah'ın girişini kapatır.
- Bir tarafın tek kalan şah soyu taşı rakip Hisar'da duruyorsa oyun beraberedir **[karar]**.

### 2.9 Oyun sonu
- **Mat:** Sırası gelen tarafın Şah'ı tehdit altında ve hiç yasal hamlesi yoksa kaybeder.
- **Pat:** Tehdit yok ama hiç yasal hamlesi yoksa **pat edilen taraf kaybeder**, pat eden kazanır.
- **Beraberlik:** 2.8'deki durumlar ve oyuncuların anlaşması.
- Tek başına kalan Şah kaybetmiş sayılmaz, Hisar'a kaçabilir.
- Tarihsel oyunda tekrar ve 50 hamle beraberliği yoktur. Ayarlara "Modern beraberlik kuralları" ekle (varsayılan kapalı): aynı konumun 3. kez oluşması veya 100 yarım hamle boyunca taş alınmaması ve piyon oynanmaması.

---

## 3. Referans testler

### 3.1 Konum yazımı (TFEN)
`<tahta> <hisarlar> <sıra> <haklar> <varışlar>`

- **tahta:** 10. yataydan 1. yataya, yataylar `/` ile ayrılır, a'dan k'ye. Sayı ardışık boş kare sayısıdır (`10` ve `11` olabilir). Harfler 2.2 ve 2.3'teki gibidir.
- **hisarlar:** iki işaret, önce `wc` sonra `bc`. Boşsa `-`.
- **sıra:** `w` veya `b`.
- **haklar:** `X`/`x` Beyaz/Siyah'ın Şah Değişimi hakkı, `C`/`c` Beyaz/Siyah'ın Hisar takası hakkı duruyor. Hep `XxCc` sırasıyla yazılır, hiçbiri yoksa `-`.
- **varışlar:** iki rakam, Beyaz ve Siyah `'X` piyonunun son yataya varış sayısı.

TFEN'i testlerde, oyun kaydında ve isolate mesajlarında ortak biçim olarak kullan.

### 3.2 Hamle sayımı (perft)
`perft(d)`, konumdan tam d yarım hamlelik bütün yasal dizilerin sayısıdır. Sayım kuralları:
- Terfi otomatiktir, tek hamle sayılır.
- Hisar'a beraberlik için girmek bir hamle, her takas seçeneği ayrı bir hamledir.
- Yerleştirmede her hedef kare, Şah Değişimi'nde her eş taş ayrı bir hamledir.
- Biten konumun (mat, pat, beraberlik) devamı 0 hamledir.

### 3.3 Konumlar
Biçim: `no | TFEN | perft(1) perft(2) ... | ne sınanıyor`. Şah Değişimi ayarı açıktır.

```
R01 | e1c1w1w1c1e/rntzvkgztnr/'r'n't'z'v'k'g'e'c'w'x/11/11/11/11/'X'W'C'E'G'K'V'Z'T'N'R/RNTZGKVZTNR/E1C1W1W1C1E -- w XxCc 00 | 24 576 14518 365893 | başlangıç
R02 | 11/11/K4r5/11/11/5k5/11/11/11/11 -- w - 00 | 5 88 | şah çekilmişken a8'den bc'ye girip berabere yapmak yasal
R03 | K10/11/5r5/11/11/5k5/11/11/11/11 -- w - 00 | 4 66 | a10'dan bc'ye giriş
R04 | 11/kr9/11/11/11/11/11/10G/3R6K/10V -- w - 00 | 24 486 | Şah, Ferz, Vezir wc'ye giremez; siyah Şah da bc'ye giremez
R05 | 11/11/K10/11/11/5P4k/11/11/11/3r7 -- w C 00 | 15 336 4968 | a8'den bc'ye iki ayrı hamle: beraberlik ve f5 ile takas
R06 | 11/11/K10/11/11/5P4k/11/11/11/3r7 -- w - 00 | 14 312 4488 | takas hakkı bitmiş
R07 | 11/P10/11/11/11/5K4k/11/11/11/11 -- w C 00 | 13 65 | tahtada Şah varken Şehzade bc'ye giremez
R08 | 11/11/K10/11/11/10k/11/11/11/3r7 -P w - 00 | 7 168 1584 | dolu Hisar'a giriş yok, Şehzade a9 ve a10'a çıkabilir
R09 | 11/11/11/11/11/10k/11/10A/5K5/11 -- w - 30 | 14 48 636 | Yapma Şah k3'ten kendi Hisarına girer
R10 | 11/11/3r7/11/11/11/11/11/5K5/10k A- b - 30 | 2 22 | wc dolu, siyah Şah giremez; Hisar'daki Yapma Şah k1'i tehdit ediyor
R11 | 11/11/4r5k/11/11/1P9/11/11/11/4K6 -- w - 00 | 13 298 3823 | iki şah soyu taş: tehdide cevap zorunlu değil
R12 | 11/11/4r5k/11/11/1V9/11/11/11/4K6 -- w - 00 | 4 92 772 | tek şah soyu taş: kaçmak zorunlu
R13 | 11/5'K5/11/10r/11/k10/11/11/11/10K -- w - 00 | 3 72 468 | şah çekilmişken f9-f10 Şehzade terfisi yasal savunma
R14 | 11/5r5/10k/11/11/5K5/11/11/11/11 -P b - 00 | 20 209 | f9xf5 Şah'ı alır, tek kalan Şehzade bc'de: berabere
R15 | 'X10/1k9/11/11/11/r10/11/11/11/10K -- b - 10 | 25 69 | bekleyen piyon alınamaz, a sütununu kapatır
R16 | e4k4'X/11/2'r8/11/3r1n5/4V6/11/11/11/K10 -- w - 10 | 9 239 | yerleştirme yalnızca e5 (kendi Veziri kalkar, çatal) ve b9 (a10'daki Fil kaçamaz)
R17 | 5k4'X/11/'w10/3r7/5n5/4K6/11/11/11/11 -- w - 10 | 4 121 | çatal karesinde Şah var: yerleştirme yok
R18 | 3r7/2'X8/11/11/11/k10/11/5V5/11/10K -- w - 10 | 9 197 | ikinci varış f3'e gider, oradaki kendi Vezir kalkar; c9xd10'da iki taş birden kalkar
R19 | 3r7/2'X8/11/11/11/k10/11/5K5/11/11 -- w - 10 | 8 192 | f3'te Şah var: piyon c10'a yürüyemez, d10'u alamaz
R20 | 11/2'X8/11/11/11/k10/11/11/11/10K -- w - 20 | 4 20 | üçüncü varış: Yapma Şah
R21 | 11/10k/5r5/11/11/11/1'G9/R6E3/11/5K5 -- w X 00 | 9 210 | Şah Değişimi: a3, b4, h3 ile
R22 | 11/10k/5r5/11/11/11/1'G9/R6E3/11/5K5 -- w - 00 | 6 138 | hak kullanılmış
R23 | 5K5/11/11/11/5r5/1'R9/10k/V10/11/11 -- w X 00 | 5 120 | Şah f10'dayken piyonla değişim yok, a3 Vezir'le var
R24 | 10k/3R7/11/11/11/2'r8/2'G8/11/11/K8R1 -- b x 00 | 1 40 | pat değil: tek hamle Şah Değişimi
R25 | 10k/3R7/11/11/11/2'r8/2'G8/11/11/K8R1 -- b - 00 | 0 | pat: Beyaz kazanır
R26 | 10k/11/11/11/11/11/11/11/10R/K8R1 -- b - 00 | 0 | mat
R27 | 10k/11/11/6't4/11/3n7/11/11/10R/K8R1 -- b x 00 | 2 80 | mat değil: iki Şah Değişimi var
R28 | T3wE'X4/K1'T6'n1/Pg1CV1Z1'E2/3g3'V3/11/1'c9/'g7Z2/ez8k/1n3n1'e1'k1/'C4'N2'x1'R -- w xCc 11 | 42 1532 63287 | karma
R29 | 3'Xe1zV3/'Gt9/7t'r'n1/2z2'g1v3/g2C2't'e1'w1/1'c1K2Zp1T1/1'e1rV2'KCg1/1Z2'v1z3k/2'k7C/7'x3 -P w XCc 11 | 40 1953 74410 | karma
R30 | K5't1k2/1E9/5'g5/5R5/11/6N1e2/2'g2'w2'n't1/4n2'C3/3'c1w3'GA/2'x1c1w4 -- w XxCc 31 | 33 924 31122 | karma
R31 | 11/C1r5C'X1/K7'k2/zv2n3'r2/1V1V'R5'g/3C1k1'gW2/5g4'T/11/1'w1'Z2'Z'k3/3r'xZ4p -- w Xc 01 | 31 1652 49530 | karma
```

R01 için `perft(5)` = 9709736 (isteğe bağlı, uzun sürer).

Sayı tutmazsa kök hamleleri tek tek say (divide), farkın çıktığı hamleyi bul, Bölüm 2'deki ilgili maddeyi yeniden oku.

### 3.4 Hamle sonrası konum
Biçim: `no | önceki TFEN | hamle | sonraki TFEN | açıklama`. Hakların tükenmesini ve terfilerin doğru taşa olmasını sınar.

```
H01 | 11/11/K10/11/11/5P4k/11/11/11/3r7 -- w C 00 | a8-bc, f5 ile takas | 11/11/11/11/11/5K4k/11/11/11/3r7 -P b - 00 | Şah f5'te, Şehzade bc'de, takas hakkı bitti
H02 | 11/5'K5/11/10r/11/k10/11/11/11/10K -- w - 00 | f9-f10 | 5P5/11/11/10r/11/k10/11/11/11/10K -- b - 00 | Şah Piyonu Şehzade oldu (Şah değil)
H03 | 11/5r5/10k/11/11/5K5/11/11/11/11 -P b - 00 | f9xf5 | 11/11/10k/11/11/5r5/11/11/11/11 -P w - 00 | oyun berabere bitti
H04 | e4k4'X/11/2'r8/11/3r1n5/4V6/11/11/11/K10 -- w - 10 | k10@e5 | e4k5/11/2'r8/11/3r1n5/4'X6/11/11/11/K10 -- b - 10 | kendi Vezir kalktı
H05 | 3r7/2'X8/11/11/11/k10/11/5V5/11/10K -- w - 10 | c9xd10 | 11/11/11/11/11/k10/11/5'X5/11/10K -- b - 20 | piyon f3'te, d10 Kalesi ve f3 Veziri kalktı, varış 2
H06 | 11/2'X8/11/11/11/k10/11/11/11/10K -- w - 20 | c9-c10 | 2A8/11/11/11/11/k10/11/11/11/10K -- b - 30 | Yapma Şah oldu (Şehzade değil), varış 3
H07 | 11/10k/5r5/11/11/11/1'G9/R6E3/11/5K5 -- w X 00 | f1<>b4 | 11/10k/5r5/11/11/11/1K9/R6E3/11/5'G5 -- b - 00 | yer değiştirdiler, değişim hakkı bitti
H08 | 11/2'X8/11/11/11/k10/11/11/11/10K -- w - 00 | c9-c10 | 2'X8/11/11/11/11/k10/11/11/11/10K -- b - 10 | ilk varış: bekleyen piyon, varış 1
```

### 3.5 Boş tahtada taş hareketleri
```
Zürafa f5                      : e1 g1 a4 b4 j4 k4 a6 b6 j6 k6 e9 g9 e10 g10
Zürafa f5, kendi taşı g6'da    : e1 g1 a4 b4 j4 k4 a6 b6 e9 e10
Zürafa f5, rakip taş e8'de     : e1 g1 a4 b4 j4 k4 a6 b6 j6 k6 g9 g10
Zürafa f5, rakip taş e9'da     : e1 g1 a4 b4 j4 k4 a6 b6 j6 k6 e9 g9 g10
Öncü f5                        : b1 j1 c2 i2 d3 h3 d7 h7 c8 i8 b9 j9 a10 k10
Öncü f5, herhangi taş g6'da    : b1 j1 c2 i2 d3 h3 d7 c8 b9 a10
Deve f5                        : e2 g2 c4 i4 c6 i6 e8 g8
Fil f5                         : d3 h3 d7 h7
Mancınık f5                    : f3 d5 h5 f7
```

### 3.6 Simetri testi
Oyun, tahtayı 180° döndürüp renkleri değiştirince aynı kalır. Her R ve H satırını böyle dönüştürüp yeniden çalıştır: kare numarası `s` yerine `109 - s`, büyük/küçük harfler, sıra, haklar, varışlar ve iki Hisar yer değiştirir. R sayıları değişmemeli, H sonuçları dönüştürülmüş haliyle eşleşmelidir. Siyah tarafına özgü hataları bu test yakalar.
