; PCM5102 I2S Firmware (48 kHz stereo, internal PLL — no MCLK required)
;
; Verified @ 50 MHz system clock via scripts/nco_tuning.py:
;   BCLK = 1.536 MHz (16-bit stereo): tuning = 0x07DD44 (actual 1,535,999.78 Hz)
;   BCLK = 3.072 MHz (32-bit slot):   tuning = 0x0FBA88 (actual 3,071,999.55 Hz)
;   LRCK = 48.000 kHz:                tuning = 0x003EEA (actual    47,999.62 Hz)
;
; NOTE: Replaces legacy firmware/i2s_clocks.s & i2s_firmware.s constants, which
; had incorrect NCO tuning words (0x2D1A94 / 0x0B46A5 / 0x00199A) and MODE_NCO=0x01
; (actual RTL MODE_NCO_CLK in rtl/timer_coproc.v is 0x03).
;
; Pin mapping (Basys3 PMOD JA -> PCM5102):
;   JA1 (Pin 0): BCK  (Timer 0 NCO -> 1.536 MHz)
;   JA2 (Pin 1): LCK  (Timer 1 NCO -> 48 kHz)
;   JA3 (Pin 2): DIN  (CPU data out)
;   PCM5102 pads: SCK=GND, FMT=GND, FLT=GND, DEMP=GND, XSMT=3.3V

MODE_NCO_CLK    = 0x03

; Timer 0: BCK = 1.536 MHz (0x07DD44)
BCK_TUNING_LO   = 0xDD44
BCK_TUNING_HI   = 0x07

; Timer 1: LCK = 48 kHz (0x003EEA)
LRCK_TUNING_LO  = 0x3EEA
LRCK_TUNING_HI  = 0x00
