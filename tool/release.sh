#!/bin/bash
# Yayın APK'sını derler ve eski sürümün üstüne, ilerleme silinmeden kurulabileceğini denetler.
# Kullanım: tool/release.sh   Çıktı: build/kelime-defteri.apk
set -euo pipefail
cd "$(dirname "$0")/.."

APP_ID=com.harun.kelime
# 1.0.2'den beri kullanılan imza. Başka anahtarla imzalanan APK güncelleme olarak kurulamaz.
CERT=68589b2a8391e094c6e1e95268860fec3aeb53df6858c77b7b099473d00c962f

fail() { echo "HATA: $1" >&2; exit 1; }
code() { sed -n 's/^version: .*+\([0-9]*\).*/\1/p'; }

[ -f android/key.properties ] || fail "android/key.properties yok; yayın anahtarı olmadan derlenen APK güncelleme olarak kurulamaz."
new=$(code < pubspec.yaml)
last=$(git tag -l 'v2.*' --sort=-v:refname | head -1)
[ -n "$last" ] || fail "Önceki sürüm etiketi yok; git fetch --tags çalıştır."
old=$(git show "$last:pubspec.yaml" | code)
[ "$new" -gt "$old" ] || fail "Sürüm kodu ($new), $last sürümündekinden ($old) büyük olmalı."

flutter analyze
flutter test
flutter build apk --release

sdk=${ANDROID_HOME:-$(sed -n 's/^sdk.dir=//p' android/local.properties)}
bt=$(ls -d "$sdk"/build-tools/* | sort -V | tail -1)
apk=build/app/outputs/flutter-apk/app-release.apk
# Çıktı önce değişkene alınır: pipefail ile "| grep -q" doğru APK'yı da reddedebiliyor.
certs=$("$bt/apksigner" verify --print-certs "$apk")
info=$("$bt/aapt2" dump badging "$apk")
[[ "$certs" == *"SHA-256 digest: $CERT"* ]] || fail "İmza önceki sürümlerle aynı değil."
[[ "$info" == "package: name='$APP_ID' versionCode='$new'"* ]] || fail "Uygulama kimliği ya da sürüm kodu yanlış."

cp "$apk" build/kelime-defteri.apk
echo "Tamam: build/kelime-defteri.apk ($last üstüne kurulabilir)"
shasum -a 256 build/kelime-defteri.apk
