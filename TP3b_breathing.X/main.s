; TP3b : effet "respiration" sur LD0 (RC0), un cycle complet dure 2 s
; PWM3 a 500 Hz. A chaque interruption du Timer2 (toutes les 4 ms) on change
; un peu le rapport cyclique : 250 pas pour monter (1 s), 250 pas pour descendre (1 s).
; Tout se fait avec le materiel et les interruptions, la boucle infinie est vide.

PROCESSOR 18F25K40
#include <xc.inc>

; Configuration ================================================================
config FEXTOSC = OFF           ; Pas de source d'horloge externe
config RSTOSC = HFINTOSC_64MHZ ; Horloge interne de 64 MHz
config WDTE = OFF              ; On desactive le watchdog timer

; Variable en RAM ==============================================================
; DIR : sens de la respiration, bit 0 = 0 la LED s'allume, bit 0 = 1 elle s'eteint
DIR     EQU 0x00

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
    bcf     TRISC, 0           ; RC0 en sortie (LD0)
    clrf    DIR                ; on commence par allumer la LED

    call    init_timer2        ; Timer2 : PWM a 500 Hz, interruption toutes les 4 ms
    call    init_pwm3          ; PWM3 : rapport cyclique 0 % au depart
    call    init_pps           ; la sortie de PWM3 va sur RC0 (LD0)
    call    init_interruptions ; interruption du Timer2
    goto    loop

loop:
    goto    loop               ; boucle vide, tout est fait par l'interruption

; Timer2 : periode 2 ms (500 Hz), interruption toutes les 4 ms =================
; 2 ms x 16 000 000 = 32 000 coups, 32 000 / 128 = 250 donc T2PR = 249
; Postscaler 2 : le Timer2 declenche une interruption toutes les 2 expirations
; donc toutes les 4 ms. 2 s / 4 ms = 500 interruptions par cycle (250 + 250)
init_timer2:
    banksel T2CON
    movlw   0b00000001         ; horloge du Timer2 = Fosc/4
    movwf   T2CLKCON
    movlw   249                ; T2PR = 249, donc T2PR + 1 = 250
    movwf   T2PR
    clrf    T2TMR              ; compteur a 0
    movlw   0b11110001         ; timer ON (1), prescaler 128 (111), postscaler 2 (0001)
    movwf   T2CON
    return

; PWM3 : rapport cyclique de 0 a 100 % =========================================
; Rapport cyclique sur 10 bits : 100 % = 4 x 250 = 1000
; On ne change que PWM3DCH (8 bits forts) : +1 sur PWM3DCH = +4 sur le rapport
; PWM3DCH va de 0 (0 %) a 250 (100 %), soit 250 pas
init_pwm3:
    banksel PWM3CON
    clrf    PWM3DCH            ; rapport cyclique a 0 % au depart
    clrf    PWM3DCL            ; 2 bits faibles = 0
    movlw   0b10000000         ; EN = 1 : on active PWM3
    movwf   PWM3CON
    return

; PPS : la sortie de PWM3 pilote RC0 (LD0) =====================================
init_pps:
    banksel RC0PPS
    movlw   0x07               ; code de PWM3 dans RxyPPS
    movwf   RC0PPS
    return

; Interruptions ================================================================
init_interruptions:
    bsf     INTCON, 5          ; IPEN = 1 : on active les priorites

    banksel IPR4
    bsf     IPR4, 1            ; TMR2IP = 1 : Timer2 en haute priorite
    banksel PIR4
    bcf     PIR4, 1            ; TMR2IF = 0 : pas d'interruption en attente
    banksel PIE4
    bsf     PIE4, 1            ; TMR2IE = 1 : on autorise l'interruption du Timer2

    bsf     INTCON, 7          ; GIEH = 1 : haute priorite active
    return

; Routines d'interruption ======================================================
; Haute priorite : Timer2, toutes les 4 ms
High_ISR:
    banksel PIR4
    bcf     PIR4, 1            ; TMR2IF = 0 : on remet le drapeau a 0
    banksel PWM3DCH
    btfsc   DIR, 0             ; DIR = 0 ? (la LED s'allume)
    goto    descente           ; non, la LED s'eteint

monte:
    incf    PWM3DCH, f         ; rapport cyclique + 1 pas
    movlw   250
    subwf   PWM3DCH, w         ; W = PWM3DCH - 250 (donne 0 si PWM3DCH = 250)
    btfsc   STATUS, 2          ; Z = 1 ? (maximum atteint)
    bsf     DIR, 0             ; oui, on passe en descente
    retfie  1                  ; retour, on restaure W, STATUS et BSR

descente:
    decf    PWM3DCH, f         ; rapport cyclique - 1 pas
    btfsc   STATUS, 2          ; Z = 1 ? (0 % atteint)
    bcf     DIR, 0             ; oui, on repasse en montee
    retfie  1                  ; retour, on restaure W, STATUS et BSR

Low_ISR:
    retfie                     ; pas utilisee dans ce TP

end
