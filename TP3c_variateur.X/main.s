; TP3c : variateur de luminosite sur LDM1 (RB4), pilote par BP0 et BP1
; 5 paliers : 0 %, 25 %, 50 %, 75 %, 100 % avec une transition d'environ 500 ms entre deux paliers
; LD0 a LD7 (RC0-RC7) montrent le palier : 0, 2, 4, 6 ou 8 LEDs allumees
; BP1 : palier en plus, BP0 : palier en moins

PROCESSOR 18F25K40
#include <xc.inc>

; Configuration ================================================================
config FEXTOSC = OFF           ; Pas de source d'horloge externe
config RSTOSC = HFINTOSC_64MHZ ; Horloge interne de 64 MHz
config WDTE = OFF              ; On desactive le watchdog timer

; Variables en RAM =============================================================
NIVEAU  EQU 0x00               ; palier voulu : 0 (0 %) a 4 (100 %)
CIBLE   EQU 0x01               ; valeur voulue pour CCPR1H : 0, 62, 124, 186 ou 248
PRET    EQU 0x02               ; bit 0 = 1 : on peut prendre en compte un nouvel appui
REBOND  EQU 0x03               ; anti-rebond : nombre d'interruptions a attendre (13 x 7,936 ms = 103 ms)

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
    call    init_variables     ; variables a 0
    call    init_leds          ; LD0-LD7 en sortie
    call    init_boutons       ; BP0 et BP1 en entree avec pull-up
    call    init_timer2        ; Timer2 : PWM a environ 500 Hz, interruption toutes les 8 ms
    call    init_ccp1          ; CCP1 en mode PWM : rapport cyclique 0 % au depart
    call    init_pps           ; la sortie de CCP1 va sur RB4 (LDM1)
    call    init_interruptions ; interruption du Timer2
    goto    loop

loop:
    goto    loop               ; boucle vide, tout se fait dans l'interruption

; Variables ====================================================================
init_variables:
    clrf    NIVEAU             ; palier 0 (0 %) au depart
    clrf    CIBLE              ; valeur voulue = 0
    clrf    PRET               ; il faut d'abord voir les boutons relaches
    clrf    REBOND             ; pas d'anti-rebond en cours
    return

; LD0 a LD7 : temoin du palier =================================================
init_leds:
    clrf    TRISC              ; RC0-RC7 en sortie (LD0-LD7)
    clrf    LATC               ; toutes les LEDs eteintes
    return

; Boutons BP0 (RA7) et BP1 (RA6) ===============================================
; Un bouton appuye donne 0, au repos il vaut 1 grace au pull-up
init_boutons:
    banksel ANSELA
    bcf     ANSELA, 7          ; RA7 (BP0) en numerique
    bcf     ANSELA, 6          ; RA6 (BP1) en numerique
    bsf     WPUA, 7            ; pull-up sur BP0
    bsf     WPUA, 6            ; pull-up sur BP1
    return

; Timer2 : periode environ 2 ms (500 Hz), interruption toutes les 8 ms =========
; On veut que 100 % = 4 x (T2PR + 1) soit un multiple de 4 paliers de 25 %
; Avec T2PR = 247 : T2PR + 1 = 248 et CCPR1H va de 0 a 248, donc 25 % = 62 exactement
; Periode = 248 x 128 / 16 000 000 = 1,984 ms (environ 504 Hz)
; Postscaler 4 : une interruption toutes les 4 expirations = 7,936 ms
; 62 pas de 7,936 ms = 492 ms, donc environ 500 ms entre deux paliers
init_timer2:
    banksel T2CON
    movlw   0b00000001         ; horloge du Timer2 = Fosc/4
    movwf   T2CLKCON
    movlw   247                ; T2PR = 247, donc T2PR + 1 = 248
    movwf   T2PR
    clrf    T2TMR              ; compteur a 0
    movlw   0b11110011         ; timer ON (1), prescaler 128 (111), postscaler 4 (0011)
    movwf   T2CON
    return

; CCP1 en mode PWM : rapport cyclique ========================================
; PWM3 ne peut pas sortir sur le PORTB (RB4 = LDM1), mais CCP1 oui, donc on utilise CCP1
; On ne change que CCPR1H (8 bits forts) : +1 sur CCPR1H = +4 sur le rapport sur 10 bits
; CCPR1H = 0 : 0 %, CCPR1H = 248 : 100 %
init_ccp1:
    banksel CCP1CON
    clrf    CCPR1H             ; rapport cyclique a 0 % au depart
    clrf    CCPR1L             ; 2 bits faibles = 0
    movlw   0b10011100         ; EN = 1 (module actif), FMT = 1 (8 bits forts dans CCPR1H), mode PWM (1100)
    movwf   CCP1CON
    return

; PPS : la sortie de CCP1 pilote RB4 (LDM1) =====================================
init_pps:
    banksel ANSELB
    bcf     ANSELB, 4          ; RB4 en numerique
    bcf     TRISB, 4           ; RB4 en sortie
    banksel RB4PPS
    movlw   0x05               ; code de CCP1 dans RxyPPS
    movwf   RB4PPS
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
; Haute priorite : Timer2, toutes les 8 ms
; 1) on regarde les boutons (BP1 : palier + 1, BP0 : palier - 1), sauf pendant l'anti-rebond
; 2) on rapproche CCPR1H de CIBLE d'un pas
High_ISR:
    banksel PIR4
    bcf     PIR4, 1            ; TMR2IF = 0 : on remet le drapeau a 0

    movf    REBOND, f          ; REBOND = 0 ?
    btfsc   STATUS, 2
    goto    boutons            ; oui : on regarde les boutons
    decf    REBOND, f          ; non : anti-rebond en cours (100 ms), on ne lit pas les boutons
    goto    rampe              ; mais la transition continue

boutons:
    btfss   PORTA, 6           ; BP1 appuye (0) ?
    goto    bp1                ; oui
    btfss   PORTA, 7           ; BP0 appuye (0) ?
    goto    bp0                ; oui
    bsf     PRET, 0            ; aucun bouton appuye : on autorise le prochain appui
    goto    rampe

bp1:
    btfss   PRET, 0            ; appui deja pris en compte ?
    goto    rampe              ; oui : on attend que le bouton soit relache
    bcf     PRET, 0
    movlw   4
    subwf   NIVEAU, w          ; W = NIVEAU - 4 (donne 0 si NIVEAU = 4)
    btfsc   STATUS, 2          ; Z = 1 ? (deja au maximum)
    goto    rampe              ; oui : rien a faire
    incf    NIVEAU, f          ; palier + 1
    rlncf   LATC, f            ; on decale de 2 vers la gauche
    rlncf   LATC, f
    bsf     LATC, 0            ; et on allume les 2 nouvelles LEDs
    bsf     LATC, 1
    movlw   62                 ; CIBLE = CIBLE + 62 (25 %)
    addwf   CIBLE, f
    movlw   13                 ; 13 x 7,936 ms = 103 ms
    movwf   REBOND             ; on ignore les boutons pendant 100 ms
    goto    rampe

bp0:
    btfss   PRET, 0            ; appui deja pris en compte ?
    goto    rampe              ; oui : on attend que le bouton soit relache
    bcf     PRET, 0
    movf    NIVEAU, f          ; NIVEAU = 0 ?
    btfsc   STATUS, 2
    goto    rampe              ; oui : deja au minimum, rien a faire
    decf    NIVEAU, f          ; palier - 1
    rrncf   LATC, f            ; on decale de 2 vers la droite
    rrncf   LATC, f
    bcf     LATC, 7            ; et on eteint les 2 LEDs en trop
    bcf     LATC, 6
    movlw   62                 ; CIBLE = CIBLE - 62 (25 %)
    subwf   CIBLE, f
    movlw   13                 ; 13 x 7,936 ms = 103 ms
    movwf   REBOND             ; on ignore les boutons pendant 100 ms
    goto    rampe

; Transition : on compare CCPR1H a CIBLE et on bouge d'un pas
rampe:
    banksel CCPR1H
    movf    CIBLE, w
    subwf   CCPR1H, w         ; W = CCPR1H - CIBLE
    btfsc   STATUS, 2          ; Z = 1 ? (CCPR1H = CIBLE)
    retfie  1                  ; oui : rien a faire
    btfsc   STATUS, 0          ; C = 1 ? (CCPR1H est plus grand que CIBLE)
    goto    descend            ; oui : on baisse
    incf    CCPR1H, f         ; non : on monte d'un pas
    retfie  1                  ; retour, on restaure W, STATUS et BSR

descend:
    decf    CCPR1H, f         ; on baisse d'un pas
    retfie  1                  ; retour, on restaure W, STATUS et BSR

Low_ISR:
    retfie                     ; pas utilisee dans ce TP

end
    
