#!/bin/bash
# Compila, empacota e assina o módulo em gravamenos.apk.
# FERRAMENTAS: pasta do SDK com aapt2, d8, zipalign e apksigner. ANDROID_JAR: android.jar da API 29.
cd "$(dirname "$0")" || exit 1
T=${FERRAMENTAS:?indique a pasta build-tools do SDK}; A=${ANDROID_JAR:?indique o android.jar}
grep -q 'com\.exemplo\.' AndroidManifest.xml src/br/on7/gravamenos/Hook.java && { echo "troque com.exemplo.musica pelo pacote do app"; exit 1; }
command -v javac >/dev/null || javac() { java -m jdk.compiler/com.sun.tools.javac.Main "$@"; }   # Java sem o atalho javac
J="javac -source 1.8 -target 1.8 -Xlint:-options -encoding UTF-8"
rm -rf build; mkdir -p build/stubs build/classes build/dex
$J -d build/stubs $(find stubs -name '*.java') && $J -cp build/stubs -d build/classes src/br/on7/gravamenos/Hook.java || exit 1
$T/d8 --min-api 29 --classpath build/stubs --output build/dex $(find build/classes -name '*.class') || exit 1
$T/aapt2 link -o build/base.apk --manifest AndroidManifest.xml -I $A --min-sdk-version 29 --target-sdk-version 29 --version-code 2 --version-name 1.1 || exit 1
python3 -I - <<'PY'
import zipfile
with zipfile.ZipFile('build/base.apk','a',zipfile.ZIP_DEFLATED) as z:
    z.write('build/dex/classes.dex','classes.dex'); z.write('assets/xposed_init','assets/xposed_init')
PY
$T/zipalign -f 4 build/base.apk build/alinhado.apk || exit 1
# chave local, criada na primeira vez; guarde-a para poder atualizar o módulo sem desinstalar
[ -f chave.jks ] || keytool -genkeypair -keystore chave.jks -storepass gravamenos -alias on7 -keyalg RSA -keysize 2048 -validity 10000 -dname "CN=local" >/dev/null 2>&1
$T/apksigner sign --ks chave.jks --ks-pass pass:gravamenos --out gravamenos.apk build/alinhado.apk && $T/apksigner verify gravamenos.apk && echo "pronto: gravamenos.apk"
