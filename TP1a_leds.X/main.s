; TP1a : on allume LD0
; LD0 est branchee sur RC0 (port 11 du PIC : RC0/ANC0)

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
    bcf     TRISC, 0           ; RC0 en sortie
    bsf     LATC, 0            ; on allume LD0
    goto    loop

loop:
    goto    loop               ; boucle infinie, on ne fait rien

; Routines d'interruption ======================================================
High_ISR:
    retfie                     ; pas utilisee dans ce TP

Low_ISR:
    retfie                     ; pas utilisee dans ce TP

end
