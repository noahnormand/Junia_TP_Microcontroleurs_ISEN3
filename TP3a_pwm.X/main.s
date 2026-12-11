; TP3a_pwm
; PWM3 sur LD0 (RC0) : frequence 500 Hz, rapport cyclique 20 %
;
; Fosc = 64 MHz -> Tosc = 15,625 ns, Timer2 sur Fosc/4
;
; Periode : T  = (T2PR+1) x 4 x Tosc x prescaler
;              = 250 x 4 x 15,625 ns x 128 = 2 ms      -> 500 Hz
; Largeur : Tw = PWM3DC x Tosc x prescaler
;              = 200 x 15,625 ns x 128     = 400 us
; Rapport : Tw / T = 200 / (4 x 250)       = 20 %
;
; PWM3DC = 200 (10 bits) = 0b00110010 00
;   PWM3DCH = 200 >> 2        = 50
;   PWM3DCL = (200 & 3) << 6  = 0

PROCESSOR 18F25K40
#include <xc.inc>

; Configuration ================================================================
config FEXTOSC = OFF           ; Pas de source d'horloge externe
config RSTOSC = HFINTOSC_64MHZ ; Horloge interne de 64 MHz
config WDTE = OFF              ; Desactiver le watchdog timer

PSECT   code, abs

org     0x000
goto init

org     0x100

init:
    ; LD0 (RC0) en sortie
    banksel ANSELC
    bcf     ANSELC, 0          ; RC0 numerique
    bcf     TRISC, 0           ; RC0 en sortie
    clrf    LATC               ; LEDs eteintes

    ; Timer2 : 500 Hz
    banksel T2CLKCON
    movlw   0b00000001         ; horloge Fosc/4 (obligatoire pour la PWM)
    movwf   T2CLKCON
    clrf    T2HLT              ; mode libre
    clrf    T2TMR
    movlw   249                ; periode = 250 coups (0 a 249)
    movwf   T2PR

    ; PWM3 : rapport cyclique 20 %
    banksel CCPTMRS
    movlw   0b01010101         ; PWM3 sur Timer2
    movwf   CCPTMRS
    banksel PWM3DCH
    movlw   0b00110010         ; 50 sois 20% de rapport cyclique
    movwf   PWM3DCH
    clrf    PWM3DCL            

    ; PPS : sortie PWM3 sur RC0 (LD0)
    banksel RC0PPS
    movlw   0x07             ; code de sortie PWM3
    movwf   RC0PPS

    ; Demarrage
    banksel T2CON
    movlw   0b11110000         ; ON (1), prescaler 1:128 (111), postscaler 1:1 (0000)
    movwf   T2CON
    banksel PWM3CON
    movlw   0b10000000         ; EN = 1, actif a l'etat haut
    movwf   PWM3CON

loop:
    goto    loop

; Routines d'interruption ======================================================
High_ISR:
    retfie

Low_ISR:
    retfie

end


