#include <stdio.h>
#include <unistd.h>
int main(){printf("init de teste: lado=%s, outro ainda existe: a=%d t=%d\n",access("/sou_twrp",0)?"android":"twrp",!access("/a",0),!access("/t",0));return 0;}
