;BPO port 9 : RA7/ANA7/OSC1/CLKIN
;BP1 port 10: RA6/ANA6/CLKOUT/OSC2
; La valeur par défaut quand le bouton est appuyé est de 0
    
PROCESSOR 18F25K40
#include <xc.inc>

; Configuration ================================================================
config FEXTOSC = OFF           ; Pas de source d'horloge externe
config RSTOSC = HFINTOSC_64MHZ ; Horloge interne de 64 MHz
config WDTE = OFF              ; Desactiver le watchdog    timer

OCT_L equ 0x00
OCT_H equ 0x01    
DIR equ 0x02    
    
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
    ; Initialisation
    clrf TRISC
    clrf LATC
    movlw 0x01
    movwf LATC
    
    clrf OCT_H
    clrf OCT_L
    clrf DIR
    
    banksel ANSELA	
    bcf ANSELA,6	; Verifie que b0 est un bouton numérique	
    bcf ANSELA,7	; Verifie que b1 est un bouton numérique
    bsf WPUA,6		; On definis b0 comme une resistance de pull-up
    bsf WPUA,7		; On definis b0 comme une resistance de pull-up
    
   
    
    goto loop

loop:
    ; Boucle infinie
    btfss PORTA,7	; On test le bouton 0
    goto bp0
    btfss PORTA,6	; On test le bouton 1
    goto bp1
    goto compte
    
bp0 : 
    btfss DIR,0		; Si direction de bo = 1 on va à compte
    goto compte
    bcf DIR,0		; Sinon on charge nos bits de point fort et faibles 
    setf OCT_L		
    setf OCT_H
    goto compte		; On va à compte
    

bp1 :
    btfsc DIR,0		; Si direction de b1 = 1 on va à compte
    goto compte
    bsf DIR,0		; Sinon on charge nos bits de point fort et faibles 
    setf OCT_L
    setf OCT_H
    goto compte		; On va à compte 
    
    
    
compte :
    incf OCT_L,f	
    btfss STATUS,2	; On verifie si le flag zéro est à 0 ou 1
    goto loop
    incf OCT_H,f
    btfss STATUS,2	;On verifie si le flag zéro est à 0 ou 1
    goto loop
    
    btfss DIR,0
    rlncf LATC,f	; Les bits se decallent d'un cran à gauche
    btfsc DIR,0
    rrncf LATC,f	; Les bits se decallent d'un cran à droite
    goto loop		
    
    
; Routines d'interruption ======================================================    
High_ISR:
    retfie
    
Low_ISR:  
    retfie
     
end 