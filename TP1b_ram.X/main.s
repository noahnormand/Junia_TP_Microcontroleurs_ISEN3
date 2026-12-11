; TP1b : un compteur sur 2 octets en RAM, on affiche l'octet fort sur les LEDs
; LED0 port 11 : RC0/ANC0
; LED1 port 12 : RC1/ANC1/CCP2
; LED2 port 13 : RC2/ANC2/CCP1
; LED3 port 14 : RC3/ANC3/CK1/SCL1
; LED4 port 15 : RC4/ANC4/SDI1/SDA1
; LED5 port 16 : RC5/ANC5
; LED6 port 17 : RC6/ANC6/TX1
; LED7 port 18 : RC7/ANC7/RX1
; Ce programme est un soft timer : on mesure le temps en comptant
; des tours de boucle dans le logiciel.

PROCESSOR 18F25K40
#include <xc.inc>

; Configuration ================================================================
config FEXTOSC = OFF           ; Pas de source d'horloge externe
config RSTOSC = HFINTOSC_64MHZ ; Horloge interne de 64 MHz
config WDTE = OFF              ; On desactive le watchdog timer

PSECT   code, abs

OCT_L equ 0x00                 ; octet de poids faible du compteur (RAM)
OCT_H equ 0x01                 ; octet de poids fort du compteur (RAM)

; Vecteur de reset =============================================================
org     0x000
goto init

; Vecteur d'interruption haute priorite ========================================
org     0x008
goto High_ISR

; Vecteur d'interruption basse priorite ========================================
org     0x018
goto Low_ISR

; Programme principal ==========================================================
org 0x100

init:
    clrf    OCT_L              ; compteur a 0
    clrf    OCT_H
    clrf    TRISC              ; PORTC en sortie (LD0 a LD7)
    clrf    LATC               ; LEDs eteintes
    goto    loop

loop:
    incf    OCT_L,1            ; +1 sur l'octet faible
    btfsc   STATUS,2           ; si Z = 0 on saute la ligne d'apres
    incf    OCT_H,1            ; Z = 1 : l'octet faible est revenu a 0, +1 sur l'octet fort
    movff   OCT_H,LATC         ; on affiche l'octet fort sur les LEDs
    goto    loop

; Routines d'interruption ======================================================
High_ISR:
    retfie                     ; pas utilisee dans ce TP

Low_ISR:
    retfie                     ; pas utilisee dans ce TP

end
