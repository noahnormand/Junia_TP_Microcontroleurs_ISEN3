; TP2b : Timer2 avec scrutation, on inverse CMD_MATRIX a chaque expiration
; LDM1 port 25 : RB4/ANB4 (LED_M)
; CMD_MATRIX port 26 : RB5/ANB5
; Jitter : la boucle de scrutation dure un nombre de cycles qui ne tombe pas
; pile sur la periode du timer. On voit donc le front bouger un peu.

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

;    ; Timer0 en mode 8 bits, expiration toutes les 0,5 s
;    ; Toverflow = 244 x 2048 x 16 / 16 000 000 = 0,5 s
;    movlw   0b01001011         ; horloge Fosc/4 (010), synchrone (0), prescaler 2048 (1011)
;    movwf   T0CON1
;    movlw   243                ; le compteur va de 0 a 243 (244 pas)
;    movwf   TMR0H
;    clrf    TMR0L              ; compteur a 0
;    movlw   0b10001111         ; timer ON (1), mode 8 bits (0), postscaler 16 (1111)
;    movwf   T0CON0

    ; Timer2
    call    init_timer2        ; il expire toutes les 10 us

    ; CMD_MATRIX
    call    init_cmd_matrix    ; sortie vers la matrice de LEDs

    goto    loop

loop:
    ; Boucle infinie

    ; Timer2 : toutes les 10 us, on inverse CMD_MATRIX
    banksel PIR4               ; PIR4 est dans une autre banque
    btfss PIR4, 1              ; TMR2IF = 1 ? (le Timer2 a expire)
    goto loop                  ; non, on attend
    btg LATB, 5                ; oui, on inverse CMD_MATRIX
    bcf PIR4,1                 ; on remet le drapeau a 0


;    ; Timer0 : toutes les 0,5 s, on inverse LDM1
;    banksel PIR0               ;    
;    btfsc   PIR0, 5            ; TMR0IF = 1 ? (Timer0 expire)
;    btg     LATB, 4            ; oui : on inverse LDM1
;    bcf     PIR0, 5            ; on remet le drapeau a 0

    goto    loop

; Initialisation du Timer2 =====================================================
; Pour 10 us : Toverflow = (PR2 + 1) x prescaler x postscaler / (Fosc/4)
;                        = 160 x 1 x 1 / 16 000 000 = 10 us
; Ici T2PR = 16 : c'est un test pour voir le jitter (17 pas, environ 1 us)
init_timer2:
    banksel T2CON              ; registres du Timer2
    movlw   0b00000001         ; horloge Fosc/4 (0001)
    movwf   T2CLKCON
    movlw   16                 ; T2PR = 16, le compteur va de 0 a 16 (17 pas)
    movwf   T2PR
    clrf    T2TMR              ; compteur a 0
    movlw   0b10000000         ; timer ON (1), prescaler 1 (000), postscaler 1 (0000)
    movwf   T2CON
    return

; Initialisation de CMD_MATRIX ================================================
; Commande de la matrice de LEDs sur RB5
init_cmd_matrix:
    bcf     TRISB, 5           ; RB5 en sortie
    bcf     LATB, 5            ; sortie a 0 au depart
    return

; Routines d'interruption ======================================================
High_ISR:
    retfie                     ; pas utilisee dans ce TP

Low_ISR:
    retfie                     ; pas utilisee dans ce TP

end
