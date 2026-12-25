#!/bin/bash
# compila o programa de teste para o Android: precisa de java, do ecj.jar nesta pasta e do d8.jar indicado em D8
set -e; cd "$(dirname "$0")"; rm -rf classes falsas; mkdir classes falsas
java -jar ecj.jar -8 -nowarn -proc:none -d falsas $(find falso -name '*.java')
java -jar ecj.jar -8 -nowarn -proc:none -cp falsas -d classes src/*.java
java -cp "${D8:-d8.jar}" com.android.tools.r8.D8 --min-api 28 --classpath falsas --output foto-teste.zip $(find classes -name '*.class')
