#!/bin/bash
# Compila, empacota e assina um dos módulos desta pasta. O resultado fica em lsposed/<módulo>/<módulo>.apk
# Uso: FERRAMENTAS=<pasta build-tools do SDK> ANDROID_JAR=<android.jar da API 29> lsposed/compila.sh <módulo>
T=$(realpath "${FERRAMENTAS:?indique a pasta build-tools do SDK, com aapt2, d8, zipalign e apksigner}") || exit 1
A=$(realpath "${ANDROID_JAR:?indique o android.jar da API 29}") || exit 1
cd "$(dirname "$0")" || exit 1
M=$(basename "${1:-/}"); [ -f "$M/AndroidManifest.xml" ] || { echo "indique o módulo: $(dirname */AndroidManifest.xml | tr '\n' ' ')"; exit 1; }
grep -rq 'com\.exemplo\.' "$M/AndroidManifest.xml" "$M/src" && { echo "$M é um modelo: antes, troque com.exemplo.musica pelo pacote do app"; exit 1; }
command -v javac >/dev/null || javac() { java -m jdk.compiler/com.sun.tools.javac.Main "$@"; }   # Java sem o atalho javac
J="javac -source 1.8 -target 1.8 -Xlint:-options -encoding UTF-8"
B=$M/build; rm -rf "$B"; mkdir -p $B/moldes $B/classes $B/dex
# os moldes só servem para compilar: no celular, o Android e o LSPosed fornecem as classes de verdade
$J -d $B/moldes $(find moldes $M/moldes -name '*.java' 2>/dev/null) && $J -cp $B/moldes -d $B/classes $(find $M/src -name '*.java') || exit 1
$T/d8 --min-api 29 --classpath $B/moldes --output $B/dex $(find $B/classes -name '*.class') || exit 1
$T/aapt2 link -o $B/base.apk --manifest $M/AndroidManifest.xml -I "$A" --min-sdk-version 29 --target-sdk-version 29 || exit 1
python3 -I - "$M" <<'PY' || exit 1
import sys, zipfile
m = sys.argv[1]
with zipfile.ZipFile(m + '/build/base.apk', 'a', zipfile.ZIP_DEFLATED) as z:
    z.write(m + '/build/dex/classes.dex', 'classes.dex'); z.write(m + '/assets/xposed_init', 'assets/xposed_init')
PY
$T/zipalign -f 4 $B/base.apk $B/alinhado.apk || exit 1
# chave local, criada na primeira vez; guarde-a para poder atualizar os módulos sem desinstalar
[ -f chave.jks ] || keytool -genkeypair -keystore chave.jks -storepass on7lsposed -alias on7 -keyalg RSA -keysize 2048 -validity 10000 -dname "CN=local" >/dev/null 2>&1
$T/apksigner sign --ks chave.jks --ks-pass pass:on7lsposed --out $M/$M.apk $B/alinhado.apk && $T/apksigner verify $M/$M.apk && echo "pronto: lsposed/$M/$M.apk"
