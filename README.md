# Timur Satrancı (Tamerlane Chess)

Tarihsel 11×10 + 2 Hisar (112 kare) **Timur Satrancı** kurallarına sadık, tamamen çevrimdışı çalışan Flutter/Dart Android uygulaması.

## Özellikler

- **Eksiksiz kural motoru (`lib/engine/`):** 12 farklı taş türü, her biri kendi taşına terfi eden 11 piyon türü, 3 aşamalı Piyonların Piyonu (`'X`) kuralı (bekleyen piyon yerleştirme, f3/f8'e dönüş, Yapma Şah), Hisar girişi ve Hisar takası, yedek şah mekaniği, Şah Değişimi ve pat-kazanç kuralı.
- **Doğrulanmış kurallar:** 31 perft referans konumu (`R01`–`R31`), 8 hamle sonrası geçiş testi (`H01`–`H08`), boş tahta hareket doğrulaması, tüm konumlarda 180° simetri testi ve 200 rastgele oyunluk `make`/`unmake` + Zobrist + TFEN bütünlük testi.
- **Yerleşik yapay zeka (`lib/ai/`):** Negamax, alpha-beta budama, iteratif derinleştirme, quiescence arama, Zobrist geçiş tablosu ve Hisar/hareketlilik farkındalıklı değerlendirme. Kolay, Orta ve Zor seviyeleri; Android'de arka plan isolate, web önizlemede kök hamleler arası akıcı arama.
- **Tamamen çevrimdışı arayüz (`lib/ui/`):** Özel vektörel taş siluetleri (`CustomPainter`), 12,4 birimlik yakınlaştırılabilir tahta (`1×–2,5×`), motor kaynaklı canlı hareket diyagramlı taş kartları, kurallar ve deneme tahtası, dahili WAV ses efektleri, dokunsal geri bildirim, otomatik kayıt ve seviye istatistikleri. Release APK'da `INTERNET` izni bulunmaz.

## Ekran Görüntüleri

| Ana Menü | Oyun (Telefon) | Oyun (Tablet / Yatay) |
|---|---|---|
| ![Ana Menü](docs/screens/home_360x800.png) | ![Oyun Telefon](docs/screens/game_360x800.png) | ![Oyun Yatay](docs/screens/game_1280x800.png) |

| Taş Kataloğu (29 dp & 56 dp) | Kurallar | Taş Bilgi Kartı |
|---|---|---|
| ![Taşlar](docs/screens/pieces.png) | ![Kurallar](docs/screens/rules_360x800.png) | ![Taş Kartı](docs/screens/piece_card_360x800.png) |

## Kural Özeti

- **Tahta:** 11 sütun (`a`–`k`) × 10 yatay (`1`–`10`) = 110 kare + 2 Hisar (`wc` `k2` yanında, `bc` `a9` yanında). Beyaz 1. yatay tarafındadır ve oyuna başlar; Siyah dizilimi Beyaz'ın 180° döndürülmüş halidir.
- **Taşlar:** Şah (`Ş`), Şehzade (`Şz`), Yapma Şah (`YŞ`), Ferz (`Fz`, çapraz 1), Vezir (`V`, düz 1), Kale (`K`), At (`A`), Öncü (`Ö`, çapraz en az 2, ilk kare boş), Zürafa (`Z`, 1 çapraz + dışa düz en az 3), Fil (`F`, çapraz tam 2 atlayarak), Deve (`D`, 3+1 L), Mancınık (`M`, düz tam 2 atlayarak). Rok, geçerken alma ve piyonun 2 kare ilk hamlesi yoktur.
- **Piyonlar:** 1 kare düz yürür, 1 kare çapraz alır; son yatayda seçim sorulmadan kendi adına dönüşür (`'K` → Şehzade). Piyonların Piyonu (`pp`) 1. varışta bekleyen piyon olur (çatal veya kaçamayan tek taş üzerine yerleştirilebilir), 2. varışta `f3`/`f8`'e döner, 3. varışta Yapma Şah olur.
- **Şah Soyu, Şah Değişimi ve Hisar:** Birden fazla şah soyu taşı varsa şah çekme geçersizdir; tek şah soyu taş kaldığında mat, pat ve Şah Değişimi (oyun başına 1 kez) devreye girer. En yüksek rütbeli şah soyu taş boş rakip Hisar'a girerek berabere yapabilir veya başka şah soyu taşla 1 kez Hisar takası yapabilir. Kendi Hisarı'na yalnızca Yapma Şah girebilir.
- **Oyun Sonu:** Mat ve **pat** durumunda hamlesi kalmayan taraf kaybeder. İsteğe bağlı modern beraberlik kuralları (3 kez tekrar / 100 yarım hamle) ayarlardan açılabilir (varsayılan kapalı).

Tüm kesin kurallar ve referans test vektörleri [`docs/RULES.md`](docs/RULES.md) dosyasında yer alır.

## Derleme ve Test

Gereksinimler: Flutter 3.50+ (Dart 3.14+), JDK 17, Android SDK 36 (`platforms;android-36`, `build-tools;36.0.0`, `ndk;28.2.13676358`).

```bash
# Bağımlılıklar, statik analiz ve tüm testler
flutter pub get
dart format --output=none --set-exit-if-changed .
flutter analyze
flutter test

# Perft CLI (başlangıç konumu derinlik 4)
dart run tool/perft.dart

# AI Arena CLI (Zor vs Kolay, 20 oyun)
dart compile exe tool/arena.dart -o build/arena && ./build/arena

# Web geliştirme önizlemesi
flutter build web --no-web-resources-cdn --dart-define=DEV_TOOLS=true

# Android Release APK (android/key.properties yoksa otomatik debug anahtarıyla imzalanır)
flutter build apk --release
```

### Release İmzalama

Kendi imza anahtarınızla release APK üretmek için git dışındaki `android/key.properties` dosyasını oluşturun:

```properties
storePassword=<parola>
keyPassword=<parola>
keyAlias=<alias>
storeFile=/tam/yol/tamerlane-release.jks
```

## Lisanslar

- Yazı tipleri: **El Messiri** (`assets/fonts/ElMessiri-OFL.txt`) ve **IBM Plex Sans** (`assets/fonts/IBMPlexSans-OFL.txt`), SIL Open Font License 1.1 altında pakete dahildir.
- Ses efektleri (`assets/audio/*.wav`) ve taş/ikon grafikleri proje içi betiklerle üretilmiştir.
