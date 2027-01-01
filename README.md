# Kelime Defteri

İngilizce kelime ezberlemek ve her gün düzenli çalışmak için ücretsiz Android uygulaması. Reklam yok, hesap yok; kayıtların yalnızca telefonunda durur.

### [APK'yı indir](https://github.com/harunefeunver/kelime-defteri/releases/latest/download/kelime-defteri.apk)

Android 7.0 ve üzeri, yaklaşık 56 MB. Bütün sürümler: [Releases](https://github.com/harunefeunver/kelime-defteri/releases)

<p>
  <img src="docs/bugun.png" width="24%" alt="Bugün ekranı: aşama, tarih, kart sayısı ve günlük rutin">
  <img src="docs/kart.png" width="24%" alt="Kelime kartı: altı çizili kelimesi olan İngilizce cümle">
  <img src="docs/ilerleme.png" width="24%" alt="İlerleme ekranı: haftalık süre ve kelime hedefi">
  <img src="docs/hatalar.png" width="24%" alt="Hata defteri">
</p>

## Kurulum

1. Yukarıdaki bağlantıya telefonundan dokun, `kelime-defteri.apk` insin.
2. İnen dosyayı aç. Telefon izin isterse tarayıcın için "Bu kaynaktan izin ver" seçeneğini aç.
3. Kur'a dokun. Play Protect uyarısı çıkabilir, çünkü uygulama Play Store'dan gelmiyor.

Güncellemek için yeni APK'yı eskisini silmeden üstüne kur, kayıtların korunur. Uygulamayı silersen kayıtların da silinir; önce Ayarlar'dan yedek al.

iPhone için hazır kurulum dosyası yok. Mac'i olanlar kaynaktan derleyebilir.

## Neler var

- **Kartlar:** Ön yüzde cümle, arkada anlam ve telaffuz. Tekrar zamanını FSRS aralıklı tekrar algoritması belirler.
- **Hazır deste:** A1'den C1'e 757 kelime, her biri örnek cümleli. Kendi kelimelerini tek tek ya da listeden ekleyebilirsin.
- **Günlük rutin:** 1 ve 2 saatlik planlar; dinleme, okuma, konuşma ve yazma için sayaç.
- **4/3/2 konuşma sayacı:** Aynı konuyu 4, 3 ve 2 dakikada anlatma egzersizi.
- **Hata defteri:** En sık yaptığın hata haftanın gramer konusu olur.
- **İlerleme:** Haftalık süre, öğrenilen kelimeler ve seviye testi puanları.
- **Yedek:** Dosya olarak paylaşılır, başka cihazdaki kayıtlarla birleştirilebilir.

İnternet yalnızca dış kaynak bağlantılarını açarken gerekir. Seslendirme telefonun kendi konuşma motorunu kullanır.

Sorun ya da önerin varsa [Issues](https://github.com/harunefeunver/kelime-defteri/issues) bölümüne yaz.

## Kaynaktan derleme

Flutter 3.50 ve Android SDK 37 gerekir.

    flutter pub get
    flutter test
    flutter build apk --release

`android/key.properties` yoksa APK hata ayıklama anahtarıyla imzalanır ve Releases'taki sürümün üstüne kurulamaz.

iPhone: `open ios/Runner.xcworkspace`, Signing & Capabilities altında kendi Apple hesabını seç, sonra `flutter run --release`.

- `lib/store.dart`: kayıtlar, kart sırası, günlük kota, yedek birleştirme
- `lib/plan.dart`: aşamalar, günlük rutin, kaynaklar
- `lib/ui/`: ekranlar
- `tool/words_*.txt`: deste. Değiştirince `python3 tool/build_words.py en_US.txt` çalıştır.

## Üçüncü taraf içerik

Telaffuzlar [ipa-dict](https://github.com/open-dict-data/ipa-dict) (MIT, `docs/ipa-dict-LICENSE.txt`). Yazı tipleri Andika ve Hanken Grotesk (SIL OFL, `assets/fonts/`).
