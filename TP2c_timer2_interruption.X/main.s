; TP2c : Timer2 avec interruption haute priorite, on inverse CMD_MATRIX dedans
; LDM1 port 25 : RB4/ANB4 (LED_M)
; CMD_MATRIX port 26 : RB5/ANB5
; Ici on n'a plus de jitter : c'est le timer qui declenche l'interruption,
; on n'attend plus dans une boucle.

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

    ; Interruptions
    call    init_interruptions ; Timer2 en haute priorite

    goto    loop

loop:
    ; Boucle infinie

;    ; Timer0 : toutes les 0,5 s, on inverse LDM1
;    banksel PIR0               ;    
;    btfsc   PIR0, 5            ; TMR0IF = 1 ? (Timer0 expire)
;    btg     LATB, 4            ; oui : on inverse LDM1
;    bcf     PIR0, 5            ; on remet le drapeau a 0

    goto    loop               ; boucle vide, tout se passe dans l'interruption

; Initialisation du Timer2 =====================================================
; Il expire toutes les 10 us
; Toverflow = (PR2 + 1) x prescaler x postscaler / (Fosc/4)
;           = 160 x 1 x 1 / 16 000 000 = 10 us
init_timer2:
    banksel T2CON              ; registres du Timer2
    movlw   0b00000001         ; horloge Fosc/4 (0001)
    movwf   T2CLKCON
    movlw   159                ; le compteur va de 0 a 159 (160 pas)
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

; Initialisation des interruptions ============================================
; On active les priorites et Timer2 est en haute priorite
init_interruptions:
    bsf     INTCON, 5          ; IPEN = 1 : on active les priorites

    banksel IPR4
    bsf     IPR4, 1            ; TMR2IP = 1 : Timer2 en haute priorite

    banksel PIR4
    bcf     PIR4, 1            ; TMR2IF = 0 : pas d'interruption en attente

    banksel PIE4
    bsf     PIE4, 1            ; TMR2IE = 1 : on autorise l'interruption du Timer2

    bsf     INTCON, 6          ; GIEL = 1 : interruptions basse priorite actives
    bsf     INTCON, 7          ; GIEH = 1 : interruptions haute priorite actives
    return

; Routines d'interruption ======================================================
High_ISR:
    banksel PIR4
    bcf     PIR4, 1            ; TMR2IF = 0 : on remet le drapeau a 0
    btg     LATB, 5            ; on inverse CMD_MATRIX
    retfie  1                  ; retour, on remet W, STATUS et BSR comme avant

Low_ISR:
    retfie                     ; pas utilisee dans ce TP

end
