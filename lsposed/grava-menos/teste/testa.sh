#!/bin/bash
# Roda o código do módulo no computador, 100 vezes mais rápido, com um SharedPreferences de imitação.
# O app de mentira muda um valor por segundo durante 45 minutos. O certo é 1 gravação a cada 5 s, sempre.
cd "$(dirname "$0")" || exit 1
command -v javac >/dev/null || javac() { java -m jdk.compiler/com.sun.tools.javac.Main "$@"; }   # Java sem o atalho javac
C=$(mktemp -d); trap 'rm -rf "$C"' EXIT; mkdir $C/src $C/classes; cp -r ../../moldes $C/stubs; cp -r stubs/. $C/stubs/   # as classes de teste cobrem as vazias
sed -e 's/INTERVALO_MS = 5000/INTERVALO_MS = 50/' -e 's/APP = "[^"]*"/APP = "com.exemplo.musica"/' ../src/br/on7/gravamenos/Hook.java > $C/src/Hook.java
javac -nowarn -encoding UTF-8 -d $C/classes $(find $C/stubs -name '*.java') $C/src/Hook.java Teste.java 2>&1 | grep -v '^Note'
[ -f $C/classes/Teste.class ] || { echo "não compilou"; exit 1; }
# argumentos: segundos do app, semente do acaso e os minutos em que a pessoa sai da tela
java -cp $C/classes Teste 2700 1 &
java -cp $C/classes Teste 2700 2 11 21 31 &
java -cp $C/classes Teste 2700 3 $(seq 2 2 44) &
wait
