# Kelime Defteri

"En Hızlı Yoldan İngilizce Öğrenme Planı" için Flutter uygulaması. Veriler yalnızca cihazda durur.

## Kurulum

- **Android:** `kelime-defteri.apk` dosyasını telefona gönder, aç, "bilinmeyen kaynaklara izin ver" de.
- **iPhone:** Xcode kurulu bir Mac gerekir. Bu klasörde `flutter pub get`, sonra `open ios/Runner.xcworkspace`;
  Signing & Capabilities altında kendi Apple hesabını seç, telefonu bağla, `flutter run --release`.
  Ücretsiz Apple hesabıyla kurulan uygulama 7 günde bir yeniden kurulmak ister.

## Yeniden derleme

    flutter test
    flutter build apk --release

Rehber'de planın tamamına bağlantı göstermek için `--dart-define=PLAN_URL=<bağlantı>` ekle.

`android/kelime.jks` ve `android/key.properties` uygulamanın imza anahtarıdır. Sakla ve paylaşma:
başka anahtarla derlenen sürüm kurulu uygulamanın üstüne kurulamaz. Her yeni sürümde `pubspec.yaml`
içindeki `version` sonundaki sayıyı artır.

## Dosyalar

- `lib/store.dart`: kayıtlar, kart sırası, günlük kota, yedek birleştirme
- `lib/plan.dart`: plandan gelen içerik (aşamalar, günlük rutin, kaynaklar)
- `lib/ui/`: ekranlar
- `tool/words_*.txt`: deste. Değiştirince `python3 tool/build_words.py en_US.txt` çalıştır.

Aralıklı tekrar: FSRS (`fsrs` paketi). Telaffuz: ipa-dict (MIT). Yazı tipleri: Andika, Hanken Grotesk (OFL).
