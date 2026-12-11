; TP1c : chenillard sur LD0-LD7, il avance toutes les 65536 tours de boucle
; BP0 : le chenillard va dans le sens 0,1,2...7
; BP1 : le chenillard va dans le sens 7,6,5...0
; BP0 port 9 : RA7/ANA7/OSC1/CLKIN
; BP1 port 10 : RA6/ANA6/CLKOUT/OSC2
; Quand un bouton est appuye il vaut 0 (au repos il vaut 1 avec le pull-up)

PROCESSOR 18F25K40
#include <xc.inc>

; Configuration ================================================================
config FEXTOSC = OFF           ; Pas de source d'horloge externe
config RSTOSC = HFINTOSC_64MHZ ; Horloge interne de 64 MHz
config WDTE = OFF              ; On desactive le watchdog timer

OCT_L equ 0x00                 ; compteur, octet faible
OCT_H equ 0x01                 ; compteur, octet fort
DIR equ 0x02                   ; sens du chenillard : bit 0 = 0 gauche, bit 0 = 1 droite

PSECT   code, abs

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
    clrf    TRISC              ; PORTC en sortie (LD0 a LD7)
    clrf    LATC               ; LEDs eteintes
    movlw   0x01
    movwf   LATC               ; LD0 allumee au depart

    clrf    OCT_H              ; compteur a 0
    clrf    OCT_L
    clrf    DIR                ; au depart le sens est vers la gauche

    banksel ANSELA
    bcf     ANSELA,6           ; RA6 (BP1) en numerique
    bcf     ANSELA,7           ; RA7 (BP0) en numerique
    bsf     WPUA,6             ; pull-up sur BP1
    bsf     WPUA,7             ; pull-up sur BP0

    goto    loop

loop:
    btfss   PORTA,7            ; on teste BP0 (appuye = 0, on va a bp0)
    goto    bp0
    btfss   PORTA,6            ; on teste BP1 (appuye = 0, on va a bp1)
    goto    bp1
    goto    compte

bp0:
    btfss   DIR,0              ; si DIR = 0 on est deja vers la gauche, on va a compte
    goto    compte
    bcf     DIR,0              ; sinon on passe le sens vers la gauche
    setf    OCT_L              ; compteur a 65535, le chenillard avance tout de suite
    setf    OCT_H
    goto    compte

bp1:
    btfsc   DIR,0              ; si DIR = 1 on est deja vers la droite, on va a compte
    goto    compte
    bsf     DIR,0              ; sinon on passe le sens vers la droite
    setf    OCT_L              ; compteur a 65535, le chenillard avance tout de suite
    setf    OCT_H
    goto    compte

compte:
    incf    OCT_L,f            ; +1 sur l'octet faible
    btfss   STATUS,2           ; Z = 1 ? (l'octet faible est revenu a 0)
    goto    loop               ; non, on retourne dans la boucle
    incf    OCT_H,f            ; oui, +1 sur l'octet fort
    btfss   STATUS,2           ; Z = 1 ? (65536 tours faits)
    goto    loop               ; non, on retourne dans la boucle

    btfss   DIR,0
    rlncf   LATC,f             ; sens gauche : les bits se decalent d'un cran vers LD7
    btfsc   DIR,0
    rrncf   LATC,f             ; sens droite : les bits se decalent d'un cran vers LD0
    goto    loop

; Routines d'interruption ======================================================
High_ISR:
    retfie                     ; pas utilisee dans ce TP

Low_ISR:
    retfie                     ; pas utilisee dans ce TP

end
