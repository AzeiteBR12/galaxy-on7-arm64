# Testa os instaladores do on7_ram e do on7_lanterna no celular, em pastas de mentira: não mexe nos módulos instalados.
# No computador, com o endereço do adb em ON7 e os arquivos das versões publicadas:
#   adb -s $ON7 shell mkdir -p /data/local/tmp/on7-inst/ram /data/local/tmp/on7-inst/lanterna
#   adb -s $ON7 push modulos/on7_ram/{instala.sh,module.prop,system.prop} on7sempin.apk /data/local/tmp/on7-inst/ram/
#   adb -s $ON7 push modulos/on7_lanterna/{instala.sh,module.prop,service.sh} camera.msm8916.so /data/local/tmp/on7-inst/lanterna/
#   adb -s $ON7 shell 'su -mm -c "/data/adb/magisk/busybox unshare -m /system/bin/sh"' < modulos/testes/instaladores.sh
p() {
/data/adb/magisk/busybox mount --make-rprivate / || { echo "não isolei o teste"; return; }
X=/data/local/tmp/on7-inst; [ -f $X/ram/instala.sh ] && [ -f $X/lanterna/instala.sh ] || { echo "faltam os arquivos em $X"; return; }
erros=0; certo() { if [ "$2" = "$3" ]; then echo "ok   $1"; else echo "ERRO $1 ($2 | $3)"; erros=$((erros+1)); fi; }
roda() { s=$(sh "$@" 2>&1); r=$?; }; tem() { echo "$s" | grep -c "$1"; }
echo "--- on7_ram"; export M=$X/adb/modules/on7_ram; mkdir -p $X/adb/modules; R=$X/ram
mv $R/system.prop $X/g; roda $R/instala.sh; certo "sem o system.prop: recusa e não deixa nada" "$r $(tem 'falta system.prop') $(ls $X/adb/modules $X/adb | grep -c on7_ram)" "1 1 0"; mv $X/g $R/system.prop
cp $R/on7sempin.apk $X/g; head -c 3000 $X/g > $R/on7sempin.apk; roda $R/instala.sh; certo "apk cortado: recusa e não deixa nada" "$r $(tem corrompido) $(ls $X/adb/modules $X/adb | grep -c on7_ram)" "1 1 0"; mv $X/g $R/on7sempin.apk
roda $R/instala.sh; certo "instala os três arquivos" "$r $(find $M -type f | wc -l)" "0 3"; certo "o apk chegou inteiro" "$(sha256sum < $M/system/product/overlay/on7sempin/on7sempin.apk)" "$(sha256sum < $R/on7sempin.apk)"
certo "permissões" "$(stat -c %a:%u $M $M/module.prop $M/system/product/overlay/on7sempin/on7sempin.apk | tr '\n' ' ')" "755:0 644:0 644:0 "
echo velho > $M/sobra; roda $R/instala.sh; certo "atualiza por cima, sem restos" "$r $(find $M -type f | wc -l) $(ls $X/adb | wc -l)" "0 3 1"
sed 's/^id=.*/id=outro/' $R/module.prop > $X/g; cp $R/module.prop $X/h; cp $X/g $R/module.prop; roda $R/instala.sh; certo "module.prop trocado: recusa e mantém o que havia" "$r $(find $M -type f | wc -l)" "1 3"; cp $X/h $R/module.prop
echo "--- on7_lanterna"; L=$X/lanterna; mkdir -p $X/bin $X/rom; for c in setprop sleep; do printf '#!/system/bin/sh\nexit 0\n' > $X/bin/$c; chmod 755 $X/bin/$c; done
O=/data/adb/modules/on7_lanterna/system/vendor/lib/hw/camera.on7original.so; [ -s $O ] || { echo "sem a biblioteca original para o teste"; return; }; cp $O $X/rom/camera.msm8916.so; export M=$X/lant A=$X/rom/camera.msm8916.so; V=$PATH
roda $L/instala.sh; certo "fora do espaço do sistema: recusa" "$r $(tem 'su -mm') $(ls -d $M 2>/dev/null | wc -l)" "1 1 0"; export TESTE=1 PATH=$X/bin:$PATH
cp $L/camera.msm8916.so $X/g; echo "página de erro do site" > $L/camera.msm8916.so; roda $L/instala.sh; certo "biblioteca que não é biblioteca: recusa" "$r $(tem corrompida) $(ls -d $M 2>/dev/null | wc -l)" "1 1 0"; cp $X/g $L/camera.msm8916.so
roda $L/instala.sh; certo "instala" "$r $(tem Pronto)" "0 1"; H=$M/system/vendor/lib/hw; certo "guardou a original inteira" "$(sha256sum < $H/camera.on7original.so)" "$(sha256sum < $O)"; certo "a nova está no lugar" "$(sha256sum < $H/camera.msm8916.so) $(sha256sum < $A)" "$(sha256sum < $X/g) $(sha256sum < $X/g)"
roda $L/instala.sh; certo "atualiza e mantém a mesma original" "$r $(sha256sum < $H/camera.on7original.so)" "0 $(sha256sum < $O)"; certo "sem restos" "$(find $M -name '*.novo' -o -name anterior.so | wc -l)" 0
export PATH=$V; umount -l $A; rm -rf $X; echo "--- fim: $erros erro(s)"
}
p < /dev/null
