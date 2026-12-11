; TP2d : tout se fait avec des interruptions (boucle infinie vide)
; LDM1 (RB4) clignote avec une periode de 1,28 s : Timer0, basse priorite
; Chenillard sur LD0-LD7 (RC0-RC7), 125 ms par LED : Timer2, haute priorite

PROCESSOR 18F25K40
#include <xc.inc>

; Configuration ================================================================
config FEXTOSC = OFF           ; Pas de source d'horloge externe
config RSTOSC = HFINTOSC_64MHZ ; Horloge interne de 64 MHz
config WDTE = OFF              ; On desactive le watchdog timer

; Variable en RAM ==============================================================
; CPT : il compte combien d'interruptions du Timer2 (5 ms) il reste avant
; de faire avancer le chenillard. Il part de 25 et diminue de 1 a chaque
; interruption. Quand il arrive a 0, on a attendu 25 x 5 ms = 125 ms.
CPT     EQU 0x00               ; variable en RAM, adresse 0x00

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
    clrf    TRISC              ; RC0-RC7 en sortie (LD0-LD7)
    clrf    LATC
    bsf     LATC, 0            ; chenillard : LD0 allumee au depart
    bcf     TRISB, 4           ; RB4 en sortie (LDM1)
    bcf     LATB, 4            ; LDM1 eteinte au depart
    movlw   25
    movwf   CPT                ; CPT = 25 : on doit compter 25 expirations de 5 ms

    call    init_timer0        ; LDM1 : 640 ms
    call    init_timer2        ; chenillard : 5 ms
    call    init_interruptions ; Timer2 haute priorite, Timer0 basse priorite
    goto    loop

loop:
    goto    loop               ; boucle vide, tout est fait par les interruptions

; Timer0 (8 bits) : 640 ms =====================================================
; Pourquoi 640 ms : LDM1 doit avoir une periode de 1,28 s. On l'inverse a chaque
; expiration, donc allumee 0,64 s puis eteinte 0,64 s : 1,28 / 2 = 0,64 s.
; 0,64 x 16 000 000 = 10 240 000 coups
; prescaler 4096 x (TMR0H + 1) 250 x postscaler 10 = 10 240 000
init_timer0:
    banksel T0CON0
    movlw   0b01001100         ; horloge Fosc/4 (010), synchrone (0), prescaler 4096 (1100)
    movwf   T0CON1
    movlw   249                ; le compteur va de 0 a 249 (250 pas)
    movwf   TMR0H
    clrf    TMR0L              ; compteur a 0
    movlw   0b10001001         ; timer ON, mode 8 bits, postscaler 10 (1001)
    movwf   T0CON0
    return

; Timer2 : 5 ms (125 ms = 25 x 5 ms) ===========================================
; Pourquoi 5 x 25 : 125 ms = 2 000 000 coups, c'est impossible directement
; (le Timer2 ne depasse pas 524 288 coups). On prend une base plus courte qui
; divise 125 ms : 5 ms. Ensuite on compte 25 expirations : 25 x 5 ms = 125 ms.
; 0,005 x 16 000 000 = 80 000 coups
; prescaler 32 x (PR2 + 1) 250 x postscaler 10 = 80 000
init_timer2:
    banksel T2CON
    movlw   0b00000001         ; horloge Fosc/4
    movwf   T2CLKCON
    movlw   249                ; le compteur va de 0 a 249 (250 pas)
    movwf   T2PR
    clrf    T2TMR              ; compteur a 0
    movlw   0b11011001         ; timer ON, prescaler 32 (101), postscaler 10 (1001)
    movwf   T2CON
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

    banksel IPR0
    bcf     IPR0, 5            ; TMR0IP = 0 : Timer0 en basse priorite
    banksel PIR0
    bcf     PIR0, 5            ; TMR0IF = 0 : pas d'interruption en attente
    banksel PIE0
    bsf     PIE0, 5            ; TMR0IE = 1 : on autorise l'interruption du Timer0

    bsf     INTCON, 6          ; GIEL = 1 : basse priorite active
    bsf     INTCON, 7          ; GIEH = 1 : haute priorite active
    return

; Routines d'interruption ======================================================
; Haute priorite : Timer2, toutes les 5 ms
High_ISR:
    banksel PIR4
    bcf     PIR4, 1            ; TMR2IF = 0 : on remet le drapeau a 0
    decfsz  CPT, f             ; CPT = CPT - 1, on saute la ligne d'apres si CPT = 0
    retfie  1                  ; CPT pas nul : 125 ms pas encore ecoulees, on quitte l'interruption (1 = restaure W, STATUS, BSR)
    movlw   25                 ; CPT = 0 : 25 x 5 ms = 125 ms
    movwf   CPT                ; on recharge le compteur
    rlncf   LATC, f            ; LED suivante : LD0, LD1, ... LD7, LD0...
    retfie  1                  ; retour, on restaure W, STATUS et BSR

; Basse priorite : Timer0, toutes les 640 ms
Low_ISR:
    banksel PIR0
    bcf     PIR0, 5            ; TMR0IF = 0 : on remet le drapeau a 0
    btg     LATB, 4            ; on inverse LDM1 (periode 1,28 s)
    retfie                     ; retour normal

end
