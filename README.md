![Kelime Defteri](docs/kapak.png)

# Kelime Defteri

Türkçe konuşanlar için İngilizce kelime ve günlük çalışma uygulaması. Ücretsiz; hesap, reklam ve izleme yok.

### [⬇ Android için indir (APK)](https://github.com/harunefeunver/kelime-defteri/releases/latest/download/kelime-defteri.apk)

Android 7.0 ve üzeri, yaklaşık 58 MB. [Bütün sürümler](https://github.com/harunefeunver/kelime-defteri/releases)

## Nasıl çalışır?

Her gün önce tekrarı gelen kelimeleri, sonra birkaç yeni kelimeyi görürsün. Cümleyi okur, anlamı hatırlamaya çalışır, cevabı açar ve ne kadar zorlandığını seçersin. Bildiğin kelime gittikçe daha seyrek, unuttuğun kelime daha sık sorulur.

<table>
<tr>
<td width="25%"><img src="docs/bugun.png" alt="Bugün ekranı: tekrar sayısı ve günlük rutin"></td>
<td width="25%"><img src="docs/kart.png" alt="Kelime kartı: örnek cümle, anlam, okunuş ve sonraki tekrarlar"></td>
<td width="25%"><img src="docs/defter.png" alt="Hata defteri: yanlış cümleler ve doğruları"></td>
<td width="25%"><img src="docs/ilerleme.png" alt="İlerleme ekranı: haftalık süre ve öğrenilen kelimeler"></td>
</tr>
<tr>
<td valign="top"><b>Bugün</b><br>1 ya da 2 saatlik günlük plan.</td>
<td valign="top"><b>Kartlar</b><br>Cümle, anlam, okunuş ve sıradaki tekrarlar.</td>
<td valign="top"><b>Defter</b><br>En sık yaptığın hata haftanın konusu olur.</td>
<td valign="top"><b>İlerleme</b><br>Haftalık süre ve kalıcı kelimeler.</td>
</tr>
</table>

## Neler var?

- **7.645 kelime:** A1'den C2'ye, hepsi Türkçe anlamlı ve örnek cümleli.
- **Kısa seviye testi:** Nereden başlayacağını bilmiyorsan uygulama önerir.
- **Kendi kelimelerin:** Tek tek ya da liste halinde ekle, önce onlar sorulsun.
- **Sesli okuma:** Telefonunun kendi sesiyle, İngiliz ya da Amerikan aksanıyla.
- **Konuşma ve yazma:** Aynı konuyu 4, 3 ve 2 dakikada anlatıp kaydet; kısa yazılar yaz.
- **Günlük hatırlatma:** Saatini sen seç.
- **Yedek:** Kayıtlarını dosya olarak al, başka telefonda birleştir.

## Kurulum

1. Telefonundan [APK'yı indir](https://github.com/harunefeunver/kelime-defteri/releases/latest/download/kelime-defteri.apk).
2. İnen dosyayı aç. Telefon izin isterse tarayıcın için "Bu kaynaktan izin ver" seçeneğini aç.
3. Kur'a dokun. Play Protect uyarısı çıkabilir, çünkü uygulama Play Store'dan gelmiyor.

### Güncelleme

Yeni APK'yı **eskisini silmeden** üstüne kur; 2.0.0 ve sonrasındaki ilerlemen korunur. Uygulamayı silmen gerekirse önce Ayarlar'dan yedek al.

1.0.2'den geçiyorsan uygulama baştan başlar, çünkü 2.0 yeniden yazıldı ve eski kayıtları okumaz.

## Gizlilik

Uygulamanın sunucusu yoktur, kayıtların bize ya da başkasına gönderilmez. Telefonunda Android yedeklemesi açıksa kayıtlar kendi Google hesabına yedeklenebilir. Mikrofon yalnızca konuşma egzersizini kaydederken kullanılır.

Sorun ya da önerin varsa [Issues](https://github.com/harunefeunver/kelime-defteri/issues) bölümüne yaz.

---

## Kaynaktan derleme

    flutter pub get
    flutter test
    flutter build apk --release

Android kimliği `com.harun.kelime`. İmza için `android/key.properties` dosyasına `storeFile`, `storePassword`, `keyAlias`, `keyPassword` yaz; bu dosya ve anahtar depoya girmez. Dosya yoksa APK hata ayıklama anahtarıyla imzalanır ve yayımlanan sürümün üstüne kurulamaz.

Yeni sürüm için `pubspec.yaml` içindeki sürüm kodunu artır ve `tool/release.sh` çalıştır. Betik testleri, imzayı, uygulama kimliğini ve sürüm kodunu denetler; biri tutmazsa durur.

iOS: `ios/Runner.xcworkspace` dosyasını Xcode'da aç, Runner > Signing & Capabilities altında takımını seç, sonra `flutter build ipa --release`.

## Kod

- `lib/core/srs.dart`: tekrar aralığı algoritması (SM-2 temelli)
- `lib/core/plan.dart`: seviyeler, aşamalar, günlük bloklar, kaynaklar
- `lib/core/store.dart`: durum, SQLite ve yedek birleştirme
- `lib/screens/placement.dart`: kısa seviye testi
- `test/upgrade_test.dart`: yayımlanmış sürümlerin kayıtlarının yeni kodla açıldığını denetler
- `tool/demo.dart`: ekran görüntüleri için örnek kayıtlı uygulama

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
