;LED0 port 11: RC0/ANC0
;LED1 port 12: RC1/ANC1/CCP2
;LED2 port 13 : RC2/ANC2/CCP1
;LED3 port 14 : RC3/ANC3/CK1/SCL1
;LED4 port 15 : RC4/ANC4/SDI1/SDA1
;LED5 port 16 : RC5/ANC5
;LED6 port 17 : RC6/ANC6/TX1
;LED7 port 18 : RC7/ANC7/RX1
;Le programmme peut s'apparenter à un soft timaer car ça mesure le temps à base de tour de boucle dans le logiciel
    
PROCESSOR 18F25K40
#include <xc.inc>

; Configuration ================================================================
config FEXTOSC = OFF           ; Pas de source d'horloge externe
config RSTOSC = HFINTOSC_64MHZ ; Horloge interne de 64 MHz
config WDTE = OFF              ; Desactiver le watchdog	timer
	
PSECT   code, abs
   
OCT_L equ 0x00
OCT_H equ 0x01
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
    clrf OCT_L
    clrf OCT_H
    clrf TRISC
    clrf LATC
    
    
    goto loop

loop:
    ; Boucle infinie
    incf OCT_L,1
    btfsc STATUS,2
    incf OCT_H,1
    
    movff OCT_H,LATC
    
    
    goto loop

; Routines d'interruption ======================================================    
High_ISR:
    retfie
    
Low_ISR:  
    retfie
     
end