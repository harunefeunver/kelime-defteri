# Kelime Defteri

Türkçe konuşanlar için İngilizce kelime ezberi ve günlük çalışma uygulaması (Flutter, iOS ve Android). Hesap, reklam ve izleme yoktur; veriler yalnızca cihazda durur.

## Kurulum

### [APK'yı indir](https://github.com/harunefeunver/kelime-defteri/releases/latest/download/kelime-defteri.apk)

Android 7.0 ve üzeri, yaklaşık 58 MB. İnen dosyayı aç; telefon izin isterse tarayıcın için "Bu kaynaktan izin ver" seçeneğini aç ve Kur'a dokun. Play Protect uyarısı çıkabilir, çünkü uygulama Play Store'dan gelmiyor.

2.0.0, 1.0.2'nin üstüne kurulur, ama 1.x kayıtları ve yedekleri yeni sürüme aktarılmaz. Sonraki güncellemelerde yeni APK'yı eskisini silmeden üstüne kur, kayıtların korunur.

## Kaynaktan derleme

    flutter pub get
    flutter test
    flutter build apk --release

Android kimliği `com.harun.kelime`. İmza için `android/key.properties` dosyasına `storeFile`, `storePassword`, `keyAlias`, `keyPassword` yaz; bu dosya ve anahtar depoya girmez. Dosya yoksa APK hata ayıklama anahtarıyla imzalanır ve Releases'taki sürümün üstüne kurulamaz.

iOS: `ios/Runner.xcworkspace` dosyasını Xcode'da aç, Runner > Signing & Capabilities altında takımını seç, sonra `flutter build ipa --release`.

## Kod

- `lib/core/srs.dart`: tekrar aralığı algoritması (SM-2 temelli)
- `lib/core/plan.dart`: seviyeler, aşamalar, günlük bloklar, kaynaklar
- `lib/core/store.dart`: durum, SQLite ve yedek birleştirme
- `lib/screens/placement.dart`: kısa seviye testi
- `flutter test`: testler

## Deste

`assets/words/{a1..c2}.txt`, satır biçimi `kelime|tür|okunuş|anlam|*hedefi* yıldızlı cümle`. Bu dosyalar üretilir, elle değiştirme:

- `tool/deck/own/`: ilk 576 kart
- `tool/deck/meanings/`: diğer kelimelerin anlamları, gerekirse yeni cümle ve tür
- `tool/deck/fixes.txt`: düzeltmeler. Buraya `kelime|anlam|cümle|tür` satırı ekle, boş alan eskisini korur
- `tool/deck/pron.txt`: elle yazılan okunuşlar
- `tool/deck/candidates.jsonl`: `select.py` ile seçilen kelimeler ve Tatoeba cümleleri

Yeniden üretmek için ([cmudict.dict](https://github.com/cmusphinx/cmudict) gerekir):

    python3 -I tool/deck/build.py tool/deck/candidates.jsonl cmudict.dict .

Deste CC BY-SA 4.0 ile sunulur. Kaynaklar ve koşullar: `assets/licenses/deck.txt`.
