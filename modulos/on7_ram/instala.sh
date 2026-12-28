#!/system/bin/sh
# Instala ou atualiza o módulo. Passa a valer quando o celular reiniciar.
# Deixe na mesma pasta: on7sempin.apk, module.prop e system.prop. Rode com: su -c "sh /caminho/instala.sh"
T=$(cd "$(dirname "$0")" && pwd)
M=${M:-/data/adb/modules/on7_ram}; A=system/product/overlay/on7sempin/on7sempin.apk      # M só muda no teste
N=${M%/*/*}/on7_ram.novo      # monta fora da pasta dos módulos e troca no fim: uma falha no meio não deixa nada pela metade
morre() { echo "ERRO: $*"; rm -rf "$N"; exit 1; }
[ "$(id -u)" = 0 ] || morre "rode como root (su)"
case "$(getprop ro.product.device)" in o7*) ;; *) morre "este módulo é só para o Galaxy On7 (o7prolte)";; esac
for f in on7sempin.apk module.prop system.prop; do [ -s "$T/$f" ] || morre "falta $f em $T"; done
unzip -l "$T/on7sempin.apk" 2>/dev/null | grep -q AndroidManifest.xml || morre "o on7sempin.apk está cortado ou corrompido: baixe de novo"
grep -q '^id=on7_ram$' "$T/module.prop" || morre "este module.prop é de outro módulo"
rm -rf "$N"; mkdir -p "$N/${A%/*}" || morre "não criei $N"
cp "$T/on7sempin.apk" "$N/$A" && cp "$T/module.prop" "$T/system.prop" "$N/" || morre "não copiei os arquivos: falta espaço?"
cmp -s "$T/on7sempin.apk" "$N/$A" && cmp -s "$T/module.prop" "$N/module.prop" && cmp -s "$T/system.prop" "$N/system.prop" || morre "a cópia não conferiu"
chown -R 0:0 "$N"; find "$N" -type d -exec chmod 755 {} +; find "$N" -type f -exec chmod 644 {} +; chcon -R u:object_r:system_file:s0 "$N/system"
rm -rf "$N.velho"; { [ ! -e "$M" ] || mv "$M" "$N.velho"; } && mv "$N" "$M" || { [ -e "$N.velho" ] && mv "$N.velho" "$M"; morre "não troquei o módulo; o que havia continua no lugar"; }
rm -rf "$N.velho"; sync; echo "Pronto: módulo instalado. Reinicie o celular para ele valer."
