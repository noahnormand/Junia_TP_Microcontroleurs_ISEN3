; TP2a : on fait clignoter LDM1 avec le Timer0 (8 bits), toutes les 0,5 s
; LDM1 port 25 : RB4/ANB4 (LED_M)

PROCESSOR 18F25K40
#include <xc.inc>

; Configuration ================================================================
config FEXTOSC = OFF           ; Pas de source d'horloge externe
config RSTOSC = HFINTOSC_64MHZ ; Horloge interne de 64 MHz
config WDTE = OFF              ; On desactive le watchdog timer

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
    ; LDM1 sur RB4
    bcf     TRISB, 4           ; RB4 en sortie
    bcf     LATB, 4            ; LDM1 eteinte au depart

    ; Timer0 en mode 8 bits, il expire toutes les 0,5 s
    ; Toverflow = 244 x 2048 x 16 / 16 000 000 = 0,5 s
    movlw   0b01001011         ; horloge Fosc/4 (010), synchrone (0), prescaler 2048 (1011)
    movwf   T0CON1
    movlw   243                ; le compteur va de 0 a 243 (244 pas)
    movwf   TMR0H
    clrf    TMR0L              ; compteur a 0
    movlw   0b10001111         ; timer ON (1), mode 8 bits (0), postscaler 16 (1111)
    movwf   T0CON0

    banksel PIR0               ; PIR0 est dans une autre banque
    goto    loop

loop:
    btfss   PIR0, 5            ; TMR0IF = 1 ? (le timer a expire)
    goto    loop               ; non, on attend
    bcf     PIR0, 5            ; oui, on remet le drapeau a 0
    btg     LATB, 4            ; on inverse LDM1
    goto    loop

; Routines d'interruption ======================================================
High_ISR:
    retfie                     ; pas utilisee dans ce TP

Low_ISR:
    retfie                     ; pas utilisee dans ce TP

end
