; PCM5102A I2S clock and framed-sample proof at a 50 MHz emulator clock.
; Timer 0 makes BCK. Timer 1 divides BCK by 32 for phase-coherent LRCK.
; Timer 2 serializes 16-bit signed samples on both channels. The sample sign
; changes at approximately 440 Hz, producing a square test tone, not music.
;
; Basys3 PMOD JA: JA1/BCK, JA2/LCK (LRCK), JA3/DIN.
; PCM5102A: use I2S format (FMT low), SCK grounded for internal PLL mode,
; FLT/DEMP low, and XSMT high to unmute, if those pads are exposed.
; Power the breakout only within its documented VCC range. Share GND.
;
; Expected tuning words at 50 MHz:
;   BCK  0x07dd40 = 1,535,987.85 Hz
;   LRCK 0x003eea =    47,999.62 Hz
;   DIN  Timer 2 I2S_TX mode, sample phase increment 0x0259 = 440.18 Hz

; Timer 0 -> BCK, source selector 1
LUI R1, 0xF0
ORI R1, 0x00
LUI R1, 0xF0
ORI R1, 0x00
LUI R2, 0x00
ORI R2, 0x40
STORE R1, R2, 0
LUI R2, 0x07
ORI R2, 0xDD
STORE R1, R2, 1
LUI R2, 0x00
ORI R2, 0x03
STORE R1, R2, 5

; Timer 1 -> LRCK, source selector 2
LUI R1, 0xF0
ORI R1, 0x10
LUI R2, 0x00
ORI R2, 0xEA
STORE R1, R2, 0
LUI R2, 0x00
ORI R2, 0x3E
STORE R1, R2, 1
LUI R2, 0x00
ORI R2, 0x09
STORE R1, R2, 5

; Timer 2 -> DIN, source selector 3
LUI R1, 0xF0
ORI R1, 0x20
LUI R2, 0x00
ORI R2, 0x59
STORE R1, R2, 0
LUI R2, 0x00
ORI R2, 0x02
STORE R1, R2, 1
LUI R2, 0x00
ORI R2, 0x08
STORE R1, R2, 5

; Enable outputs 0..2 and route timers 0..2; leave other pins input.
LUI R1, 0xF1
ORI R1, 0x00
LUI R2, 0x00
ORI R2, 0x07
STORE R1, R2, 0
LUI R2, 0x03
ORI R2, 0x21
STORE R1, R2, 1
LUI R2, 0x00
ORI R2, 0x00
STORE R1, R2, 2
LUI R2, 0x00
ORI R2, 0x00
STORE R1, R2, 3
HALT
