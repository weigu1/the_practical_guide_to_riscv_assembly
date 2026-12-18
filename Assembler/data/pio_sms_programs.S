### Here we gather our PIO State Machine programs
### pio_sms_programs.S
### weigu.lu

### Online piasm: https://wokwi.com/tools/pioasm

### - pio_prog_toggle      - Toggle a pin with 1200Hz using a slow sm frequency
### - pio_prog_toggle_4hz  - Toggle a pin with 4 Hz using slow sm frequency and delays
### - pio_prog_toggle_1hz  - Blink an LED at 1Hz with lowest sm frequency using scratch X
### - pio_prog_ws2812b     - Interface for WS2812b LEDs (Neopixel)
### - pio_prog_dma_outx8   - DMA parallel out
### - pio_prog_dma_i2s     - DMA I2S

#ifndef PIN_PIO_SET_BASE
        .equ PIN_PIO_SET_BASE, 16
#endif
#ifndef PIN_PIO_OUT_BASE
        .equ PIN_PIO_OUT_BASE,  6
#endif
#ifndef PIN_I2S_SD
        .equ PIN_I2S_SD,       20
#endif
#ifndef PIN_I2S_SCK
        .equ PIN_I2S_SCK,      21
#endif
#ifndef PIN_WS2812b
        .equ PIN_WS2812b,      2
#endif

        .section .rodata.pio_progs, "a" # "a" means Allocatable (Read-Only)
        .balign 4

        # Toggle a pin with 1200Hz using a slow sm frequency
        .global pio_prog_toggle
pio_prog_toggle:
        # SMx_CLKDIV register; you can also use pio_smx_set_freq routine to set the freq.
        # With 0xf424 we set jitter free to 2400Hz with 150MHz system clock
        .byte  0x00     # FRAC fractional part divider (8 bit default 0x00)           +0
        .balign 2       # Half word must be aligned! to 2
        .hword 0xf424   # INT integer part divider (16 bit default 0x0001)            +2
        # SMx_EXECCTRL register
        .byte  0x00     # STATUS_N  (5bit default 0x00)                               +4
        .byte  0x0      # STATUS_SEL (2bit default 0x0)                               +5
        .byte  0x00     # WRAP_BOTTOM (5bit, default 0x00)                            +6
        .byte  0x1      # WRAP_TOP (5bit, default 0x1f)                               +7
        .byte  0x0      # OUT_STICKY (1bit, default 0x0)                              +8
        .byte  0x0      # INLINE_OUT_EN (1bit, default 0x0)                           +9
        .byte  0x00     # OUT_EN_SEL (5bit, default 0x00)                             +10
        .byte  0x00     # JMP_PIN (5bit, default 0x00)                                +11
        .byte  0x0      # SIDE_PINDIR (1bit, default 0x0)                             +12
        .byte  0x0      # SIDE_EN (1bit, default 0x0)                                 +13
        # SMx_SHIFTCTRL register
        .byte  0x00     # IN_COUNT (5bit default 0x00)                                +14
        .byte  0x0      # FJOIN_RX_GET (1bit default 0x0)                              +15
        .byte  0x0      # FJOIN_RX_PUT (1bit default 0x0)                             +16
        .byte  0x0      # AUTOPUSH (1bit default 0x0)                                 +17
        .byte  0x0      # AUTOPULL (1bit default 0x0)                                 +18
        .byte  0x1      # IN_SHIFTDIR (1bit default 0x1)                              +19
        .byte  0x1      # OUT_SHIFTDIR (1bit default 0x1)                             +20
        .byte  0x00     # PUSH_THRESH (5bit default 0x00)                             +21
        .byte  0x00     # PULL_THRESH (5bit default 0x00)                             +22
        .byte  0x0      # FJOIN_TX (1bit default 0x0)                                 +23
        .byte  0x0      # FJOIN_RX (1bit default 0x0)                                 +24
        .balign 2       # Half word must be aligned! to 2
        # SMx_INSTR register
        .hword  0x0000  # Write to ex. instr. imm. (16 bit) 0x0000 = JMP to addr 0    +26
        # SMx_PIN_CTRL register
        .byte  0x00     # OUT_BASE (5bit default 0x00) LSB                            +28
        .byte  PIN_PIO_SET_BASE # SET_BASE (5bit default 0x00) LSB                    +29
        .byte  0x00     # SIDESET_BASE  (5bit default 0x00) LSB sideset/delay         +30
        .byte  0x00     # IN_BASE (5bit default 0x00) , number 0-32                   +31
        .byte  0x00     # OUT_COUNT (6bit default 0x00) , number 0-32                 +32
        .byte  0x1      # SET_COUNT (3bit default 0x5) , number 0-5                   +33
        .byte  0x0      # SIDESET_COUNT (3bit default 0x0) , number 0-5               +34
        .balign 2       # Half word must be aligned! to 2
        # Number of program instructions (half-words)
        .hword 3        # Number of PIO instructions for this program                 +36
        # The program starts here:
        # set pins,1      : SET(111)[00000], dst pins (000) | base set pin (00001)    +38
        .hword 0xe001
        # set pins,0      : SET(111)[00000], dst pins (000) | base set pin (00000)
        .hword 0xe000
        # jmp 0           : JMP(000)[00000], condition always (000) | address (00000)
        .hword 0x0000
# .program pio_prog_toggle
# loop:
# // set pin to 1, half period with 1 clock cycle
#     set pins,1      // 1 cycle
# // set pin to 0, half period with 1 clock cycle
#     set pins,0      // 1 cycle
#     jmp loop        // 1 cycle

        .balign 4
        #  Toggle a pin with 4 Hz using slow sm frequency and delays
        .global pio_prog_toggle_4hz
pio_prog_toggle_4hz:
        # SMx_CLKDIV register; you can also use pio_smx_set_freq outine to set the freq.
        # With 0xf424 we set jitter free to 2400Hz with 150MHz system clock
        .byte  0x00     # FRAC fractional part divider (8 bit default 0x00)           +0
        .balign 2       # Half word must be aligned! to 2
        .hword 0xf424   # INT integer part divider (16 bit default 0x0001)            +2
        # SMx_EXECCTRL register
        .byte  0x00     # STATUS_N  (5bit default 0x00)                               +4
        .byte  0x0      # STATUS_SEL (2bit default 0x0)                               +5
        .byte  0x00     # WRAP_BOTTOM (5bit, default 0x00)                            +6
        .byte  0x1f     # WRAP_TOP (5bit, default 0x1f)                               +7
        .byte  0x0      # OUT_STICKY (1bit, default 0x0)                              +8
        .byte  0x0      # INLINE_OUT_EN (1bit, default 0x0)                           +9
        .byte  0x00     # OUT_EN_SEL (5bit, default 0x00)                             +10
        .byte  0x00     # JMP_PIN (5bit, default 0x00)                                +11
        .byte  0x0      # SIDE_PINDIR (1bit, default 0x0)                             +12
        .byte  0x0      # SIDE_EN (1bit, default 0x0)                                 +13
        # SMx_SHIFTCTRL register
        .byte  0x00     # IN_COUNT (5bit default 0x00)                                +14
        .byte  0x0      # FJOIN_RX_GET (1bit default 0x0)                              +15
        .byte  0x0      # FJOIN_RX_PUT (1bit default 0x0)                             +16
        .byte  0x0      # AUTOPUSH (1bit default 0x0)                                 +17
        .byte  0x0      # AUTOPULL (1bit default 0x0)                                 +18
        .byte  0x1      # IN_SHIFTDIR (1bit default 0x1)                              +19
        .byte  0x1      # OUT_SHIFTDIR (1bit default 0x1)                             +20
        .byte  0x00     # PUSH_THRESH (5bit default 0x00)                             +21
        .byte  0x00     # PULL_THRESH (5bit default 0x00)                             +22
        .byte  0x0      # FJOIN_TX (1bit default 0x0)                                 +23
        .byte  0x0      # FJOIN_RX (1bit default 0x0)                                 +24
        .balign 2       # Half word must be aligned! to 2
        # SMx_INSTR register
        .hword  0x0000  # Write to ex. instr. imm. (16 bit) 0x0000 = JMP to addr 0    +26
        # SMx_PIN_CTRL register
        .byte  0x00     # OUT_BASE (5bit default 0x00) LSB                            +28
        .byte  PIN_PIO_SET_BASE # SET_BASE (5bit default 0x00) LSB                    +29
        .byte  0x00     # SIDESET_BASE  (5bit default 0x00) LSB sideset/delay         +30
        .byte  0x00     # IN_BASE (5bit default 0x00) , number 0-32                   +31
        .byte  0x00     # OUT_COUNT (6bit default 0x00) , number 0-32                 +32
        .byte  0x1      # SET_COUNT (3bit default 0x5) , number 0-5                   +33
        .byte  0x0      # SIDESET_COUNT (3bit default 0x0) , number 0-5               +34
        .balign 2       # Half word must be aligned! to 2
        # Number of program instructions (half-words)
        .hword 21       # Number of PIO instructions for this program                 +36
        # The program starts here
        # set pins,1 [31] : SET(111)[11111], dst pins (000) | base set pin (00001)    +38
        .hword 0xff01
        # nop [31]        : MOV(101)[11111], dst Y (010) | op=nop (00) | src Y (010)
        .hword 0xbf42, 0xbf42, 0xbf42, 0xbf42, 0xbf42, 0xbf42, 0xbf42, 0xbf42, 0xab42
        # set pins,0 [31] : SET(111)[11111], dest pins (000) | base set pin (00000)
        .hword 0xff00
        # nop [31]        : MOV(101)[11111], dst Y (010) | op=nop (00) | src Y (010)
        .hword 0xbf42, 0xbf42, 0xbf42, 0xbf42, 0xbf42, 0xbf42, 0xbf42, 0xbf42, 0xaa42
        # jmp 0 [31]      : JMP(000)[11111], condition always (000) | address (00000)
        .hword 0x0000
# .program pio_prog_toggle_4hz
# loop:
# // set pin to 1, half period with 9*32+12 = 300 clock cycles
#     set pins,1 [31] // 32 cycles
#     nop [31]        // 32 cycles
#     nop [31]        // 32 cycles
#     nop [31]        // 32 cycles
#     nop [31]        // 32 cycles
#     nop [31]        // 32 cycles
#     nop [31]        // 32 cycles
#     nop [31]        // 32 cycles
#     nop [31]        // 32 cycles
#     nop [11]        // 12 cycles
# // set pin to 0, half period with 300 clock cycles
#     set pins,0 [31] // 32 cycles
#     nop [31]        // 32 cycles
#     nop [31]        // 32 cycles
#     nop [31]        // 32 cycles
#     nop [31]        // 32 cycles
#     nop [31]        // 32 cycles
#     nop [31]        // 32 cycles
#     nop [31]        // 32 cycles
#     nop [10]        // 11 cycles
#     jmp loop        // 1 cycle

        .balign 4
        # Blink an LED at 1Hz with lowest sm frequency using scratch X
        .global pio_prog_toggle_1hz
pio_prog_toggle_1hz:
        # SMx_CLKDIV register; you can also use pio_smx_set_freq outine to set the freq.
        # With 0xf424 we set jitter free to 2400Hz with 150MHz system clock
        .byte  0x00     # FRAC fractional part divider (8 bit default 0x00)           +0
        .balign 2       # Half word must be aligned! to 2
        .hword 0xf424   # INT integer part divider (16 bit default 0x0001)            +2
        # SMx_EXECCTRL register
        .byte  0x00     # STATUS_N  (5bit default 0x00)                               +4
        .byte  0x0      # STATUS_SEL (2bit default 0x0)                               +5
        .byte  0x00     # WRAP_BOTTOM (5bit, default 0x00)                            +6
        .byte  0x1f     # WRAP_TOP (5bit, default 0x1f)                               +7
        .byte  0x0      # OUT_STICKY (1bit, default 0x0)                              +8
        .byte  0x0      # INLINE_OUT_EN (1bit, default 0x0)                           +9
        .byte  0x00     # OUT_EN_SEL (5bit, default 0x00)                             +10
        .byte  0x00     # JMP_PIN (5bit, default 0x00)                                +11
        .byte  0x0      # SIDE_PINDIR (1bit, default 0x0)                             +12
        .byte  0x0      # SIDE_EN (1bit, default 0x0)                                 +13
        # SMx_SHIFTCTRL register
        .byte  0x00     # IN_COUNT (5bit default 0x00)                                +14
        .byte  0x0      # FJOIN_RX_GET (1bit default 0x0)                              +15
        .byte  0x0      # FJOIN_RX_PUT (1bit default 0x0)                             +16
        .byte  0x0      # AUTOPUSH (1bit default 0x0)                                 +17
        .byte  0x0      # AUTOPULL (1bit default 0x0)                                 +18
        .byte  0x1      # IN_SHIFTDIR (1bit default 0x1)                              +19
        .byte  0x1      # OUT_SHIFTDIR (1bit default 0x1)                             +20
        .byte  0x00     # PUSH_THRESH (5bit default 0x00)                             +21
        .byte  0x00     # PULL_THRESH (5bit default 0x00)                             +22
        .byte  0x0      # FJOIN_TX (1bit default 0x0)                                 +23
        .byte  0x0      # FJOIN_RX (1bit default 0x0)                                 +24
        .balign 2       # Half word must be aligned! to 2
        # SMx_INSTR register
        .hword  0x0000  # Write to ex. instr. imm. (16 bit) 0x0000 = JMP to addr 0    +26
        # SMx_PIN_CTRL register
        .byte  0x00     # OUT_BASE (5bit default 0x00) LSB                            +28
        .byte  PIN_PIO_SET_BASE # SET_BASE (5bit default 0x00) LSB                    +29
        .byte  0x00     # SIDESET_BASE  (5bit default 0x00) LSB sideset/delay         +30
        .byte  0x00     # IN_BASE (5bit default 0x00) , number 0-32                   +31
        .byte  0x00     # OUT_COUNT (6bit default 0x00) , number 0-32                 +32
        .byte  0x1      # SET_COUNT (3bit default 0x5) , number 0-5                   +33
        .byte  0x0      # SIDESET_COUNT (3bit default 0x0) , number 0-5               +34
        .balign 2       # Half word must be aligned! to 2
        # Number of program instructions (half-words)
        .hword 9        # Number of PIO instructions for this program                 +36
        # The program starts here
        .hword 0xe001 # set pins,1                                                    +38
        .hword 0xee3f # set x,31  [14]
        # Label first loop: delay_1
        .hword 0xbf42 # nop [31]
        .hword 0x0442 # jmp x-- delay_1 [4]
        .hword 0xe000 # set pins,0
        .hword 0xed3f # set x,31  [13]
        # Label second loop: delay_2
        .hword 0xbf42 # nop [31]
        .hword 0x0446 # jmp x-- delay_2
        .hword 0x0000 # jmp 0
# .program pio_prog_toggle_1hz
# loop:
# // set pin to 1, half period with 1200 clock cycle
#     set pins,1              // 1 cycle
#     set x,31  [19]          // 20 cycles
#     delay_1:                // Loops x+1= 32 times!
#         nop [31]            // 32 cycles
#         jmp x-- delay_1 [4] // 5 cycles if jump, so x times
# // set pin to 0, half period with 1200 clock cycle
#     set pins,0              // 1 cycle
#     set x,31  [18]          // 19 cycles (20-1 for jmp loop)
#     delay_2:                // Loops x+1=32 times!
#         nop [31]            // 32 cycles
#         jmp x-- delay_2 [4] // 5 cycle if jump, so x times
#     jmp loop                // 1 cycle

        .balign 4
        #  WS2812b (Neopixel)
        .global pio_prog_ws2812b
pio_prog_ws2812b:
        # SMx_CLKDIV register, with 18.75 we set sm to 8MHz with 150MHz system clock
        .byte  0xc0     # FRAC fractional part divider (8 bit default 0x00)           +0
        .balign 2       # Half word must be aligned! to 2
        .hword 0x0012   # INT integer part divider (16 bit default 0x0001)            +2
        # SMx_EXECCTRL register
        .byte  0x00     # STATUS_N  (5bit default 0x00)                               +4
        .byte  0x0      # STATUS_SEL (2bit default 0x0)                               +5
        .byte  0x00     # WRAP_BOTTOM (5bit, default 0x00)                            +6
        .byte  0x03     # WRAP_TOP (5bit, default 0x1f)                               +7
        .byte  0x0      # OUT_STICKY (1bit, default 0x0)                              +8
        .byte  0x0      # INLINE_OUT_EN (1bit, default 0x0)                           +9
        .byte  0x00     # OUT_EN_SEL (5bit, default 0x00)                             +10
        .byte  0x00     # JMP_PIN (5bit, default 0x00)                                +11
        .byte  0x0      # SIDE_PINDIR (1bit, default 0x0)                             +12
        .byte  0x0      # SIDE_EN (1bit, default 0x0)                                 +13
        # SMx_SHIFTCTRL register
        .byte  0x00     # IN_COUNT (5bit default 0x00)                                +14
        .byte  0x0      # FJOIN_RX_GET (1bit default 0x0)                              +15
        .byte  0x0      # FJOIN_RX_PUT (1bit default 0x0)                             +16
        .byte  0x0      # AUTOPUSH (1bit default 0x0)                                 +17
        .byte  0x1      # AUTOPULL (1bit default 0x0)                                 +18
        .byte  0x1      # IN_SHIFTDIR (1bit default 0x1)                              +19
        .byte  0x0      # OUT_SHIFTDIR (1bit default 0x1 right ( 0 = left))           +20
        .byte  0x00     # PUSH_THRESH (5bit default 0x00)                             +21
        .byte  24       # PULL_THRESH (5bit default 0x00)                             +22
        .byte  0x0      # FJOIN_TX (1bit default 0x0)                                 +23
        .byte  0x0      # FJOIN_RX (1bit default 0x0)                                 +24
        .balign 2       # Half word must be aligned! to 2
        # SMx_INSTR register
        .hword  0x0000  # Write to ex. instr. imm. (16 bit) 0x0000 = JMP to addr 0    +26
        # SMx_PIN_CTRL register
        .byte  0x00     # OUT_BASE (5bit default 0x00) LSB                            +28
        .byte  0x00     # SET_BASE (5bit default 0x00) LSB                            +29
        .byte  PIN_WS2812b # SIDESET_BASE  (5bit default 0x00) LSB sideset/delay      +30
        .byte  0x00     # IN_BASE (5bit default 0x00) , number 0-32                   +31
        .byte  0x00     # OUT_COUNT (6bit default 0x00) , number 0-32                 +32
        .byte  0x0      # SET_COUNT (3bit default 0x5) , number 0-5                   +33
        .byte  0x1      # SIDESET_COUNT (3bit default 0x0) , number 0-5               +34
        .balign 2       # Half word must be aligned! to 2
        # Number of program instructions (half-words)
        .hword 4        # Number of PIO instructions for this program                 +36
        # The program starts here
        # 1 sideset pin
        # bitloop:
        .hword 0x6221    # out x, 1 side 0 [2]                                        +38
        .hword 0x1123    # jmp !x do_zero side 1 [1]
        # do_one:
        .hword 0x1400    # jmp bitloop    side 1 [4]
        # do_zero:
        .hword 0xa442    # nop            side 0 [4]

# .program pio_prog_ws2812b
# .side_set 1
# // 1 sideset: This is our data line! Instructions do thelogic.
# bitloop:
#   out x, 1       side 0 [2] // Shift 1 bit into X (LOW 2 cycles)
#   jmp !x do_zero side 1 [1] // If bit=0, jump zero (HIGH 3 cycles)
# do_one:
#   jmp bitloop    side 1 [4] // If bit=1: HIGH 5 cycles, jmp bitloop
# do_zero:
#   nop            side 0 [4] // If bit=0, LOW 5 c. (wrap=jmp bitloop)

        .balign 4
        #  DMA parallel out
        .global pio_prog_dma_outx8
pio_prog_dma_outx8:
        # SMx_CLKDIV register; you can also use pio_smx_set_freq outine to set the freq.
        # With 0x0533 we set jitter free to 440Hz*256 with 150MHz system clock
        .byte  0x00     # FRAC fractional part divider (8 bit default 0x00)           +0
        .balign 2       # Half word must be aligned! to 2
        .hword 0x0533   # INT integer part divider (16 bit default 0x0001)            +2
        # SMx_EXECCTRL register
        .byte  0x00     # STATUS_N  (5bit default 0x00)                               +4
        .byte  0x0      # STATUS_SEL (2bit default 0x0)                               +5
        .byte  0x00     # WRAP_BOTTOM (5bit, default 0x00)                            +6
        .byte  0x00     # WRAP_TOP (5bit, default 0x1f)                               +7
        .byte  0x0      # OUT_STICKY (1bit, default 0x0)                              +8
        .byte  0x0      # INLINE_OUT_EN (1bit, default 0x0)                           +9
        .byte  0x00     # OUT_EN_SEL (5bit, default 0x00)                             +10
        .byte  0x00     # JMP_PIN (5bit, default 0x00)                                +11
        .byte  0x0      # SIDE_PINDIR (1bit, default 0x0)                             +12
        .byte  0x0      # SIDE_EN (1bit, default 0x0)                                 +13
        # SMx_SHIFTCTRL register
        .byte  0x00     # IN_COUNT (5bit default 0x00)                                +14
        .byte  0x0      # FJOIN_RX_GET (1bit default 0x0)                              +15
        .byte  0x0      # FJOIN_RX_PUT (1bit default 0x0)                             +16
        .byte  0x0      # AUTOPUSH (1bit default 0x0)                                 +17
        .byte  0x1      # AUTOPULL (1bit default 0x0)                                 +18
        .byte  0x1      # IN_SHIFTDIR (1bit default 0x1)                              +19
        .byte  0x1      # OUT_SHIFTDIR (1bit default 0x1 right ( 0 = left))           +20
        .byte  0x00     # PUSH_THRESH (5bit default 0x00)                             +21
        .byte  0x00     # PULL_THRESH (5bit default 0x00)                             +22
        .byte  0x0      # FJOIN_TX (1bit default 0x0)                                 +23
        .byte  0x0      # FJOIN_RX (1bit default 0x0)                                 +24
        .balign 2       # Half word must be aligned! to 2
        # SMx_INSTR register
        .hword  0x0000  # Write to ex. instr. imm. (16 bit) 0x0000 = JMP to addr 0    +26
        # SMx_PIN_CTRL register
        .byte  PIN_PIO_OUT_BASE # OUT_BASE (5bit default 0x00) LSB                    +28
        .byte  0x00     # SET_BASE (5bit default 0x00) LSB                            +29
        .byte  0x00     # SIDESET_BASE  (5bit default 0x00) LSB sideset/delay         +30
        .byte  0x00     # IN_BASE (5bit default 0x00) , number 0-32                   +31
        .byte  0x08     # OUT_COUNT (6bit default 0x00) , number 0-32                 +32
        .byte  0x0      # SET_COUNT (3bit default 0x5) , number 0-5                   +33
        .byte  0x0      # SIDESET_COUNT (3bit default 0x0) , number 0-5               +34
        .balign 2       # Half word must be aligned! to 2
        # Number of program instructions (half-words)
        .hword 2        # Number of PIO instructions for this program                 +36
        # The program starts here
        .hword 0x6008    # out pins,8                                                 +38
        .hword 0x0000    # jmp 0
# .program pio_prog_dma_outx8
# loop:
# // Out 8 bit at once to 8 pins
#     out pins,8      // 1 cycle
#     jmp loop        // 1 cycle

        .balign 4
        # DMA I2S
        .global pio_prog_dma_i2s
pio_prog_dma_i2s:
        # SMx_CLKDIV register; you can also use pio_smx_set_freq outine to set the freq.
        # With 0x0030D400 (48.8281) we set freq to 3.072MBit/s with 150MHz system clock
        .byte  0xD4     # FRAC fractional part divider (8 bit default 0x00)           +0
        .balign 2       # Half word must be aligned! to 2
        .hword 0x0030   # INT integer part divider (16 bit default 0x0001)            +2
        # SMx_EXECCTRL register
        .byte  0x00     # STATUS_N  (5bit default 0x00)                               +4
        .byte  0x0      # STATUS_SEL (2bit default 0x0)                               +5
        .byte  0x00     # WRAP_BOTTOM (5bit, default 0x00)                            +6
        .byte  0x07     # WRAP_TOP (5bit, default 0x1f)                               +7
        .byte  0x0      # OUT_STICKY (1bit, default 0x0)                              +8
        .byte  0x0      # INLINE_OUT_EN (1bit, default 0x0)                           +9
        .byte  0x00     # OUT_EN_SEL (5bit, default 0x00)                             +10
        .byte  0x00     # JMP_PIN (5bit, default 0x00)                                +11
        .byte  0x0      # SIDE_PINDIR (1bit, default 0x0)                             +12
        .byte  0x0      # SIDE_EN (1bit, default 0x0)                                 +13
        # SMx_SHIFTCTRL register
        .byte  0x00     # IN_COUNT (5bit default 0x00)                                +14
        .byte  0x0      # FJOIN_RX_GET (1bit default 0x0)                              +15
        .byte  0x0      # FJOIN_RX_PUT (1bit default 0x0)                             +16
        .byte  0x0      # AUTOPUSH (1bit default 0x0)                                 +17
        .byte  0x1      # AUTOPULL (1bit default 0x0)                                 +18
        .byte  0x1      # IN_SHIFTDIR (1bit default 0x1)                              +19
        .byte  0x0      # OUT_SHIFTDIR (1bit default 0x1 right ( 0 = left))           +20
        .byte  0x00     # PUSH_THRESH (5bit default 0x00)                             +21
        .byte  0x00     # PULL_THRESH (5bit default 0x00)                             +22
        .byte  0x0      # FJOIN_TX (1bit default 0x0)                                 +23
        .byte  0x0      # FJOIN_RX (1bit default 0x0)                                 +24
        .balign 2       # Half word must be aligned! to 2
        # SMx_INSTR register
        .hword  0x0000  # Write to ex. instr. imm. (16 bit) 0x0000 = JMP to addr 0    +26
        # SMx_PIN_CTRL register
        .byte  PIN_I2S_SD # OUT_BASE (5bit default 0x00) LSB                          +28
        .byte  0x00     # SET_BASE (5bit default 0x00) LSB                            +29
        .byte  PIN_I2S_SCK # SIDESET_BASE  (5bit default 0x00) LSB sideset/delay      +30
        .byte  0x00     # IN_BASE (5bit default 0x00) , number 0-32                   +31
        .byte  0x01     # OUT_COUNT (6bit default 0x00) , number 0-32                 +32
        .byte  0x0      # SET_COUNT (3bit default 0x5) , number 0-5                   +33
        .byte  0x2      # SIDESET_COUNT (3bit default 0x0) , number 0-5               +34
        .balign 2       # Half word must be aligned! to 2
        # Number of program instructions (half-words)
        .hword 8        # Number of PIO instructions for this program                 +36
        # The program starts here
        # 2 sideset pins: word select WS (2^1, LCK) and serial clock SCK (2^0, BCK)
        .hword 0xe82e   # set x,14   side 0b01                                        +38
        # Left Loop ll
        .hword 0x6001   # out pins,1 side 0b00
        .hword 0x0841   # jmp x-- ll side 0b01
        .hword 0x7001   # out pins,1 side 0b10
        .hword 0xf82e   # set x,14   side 0b11
        # Right Loop rl
        .hword 0x7001   # out pins,1 side 0b10
        .hword 0x1845   # jmp x-- rl side 0b11
        .hword 0x6001   # out pins,1 side 0b00
# .program pio_prog_i2s_16bit_out
# .side_set 2
# // 2 sideset: word select WS (2^1) and serial clock SCK (2^0)
# loop:
#   set x,14   side 0b01   // Left ch. start (WS low, SCK high)
#   ll:                    // Left loop
#     out pins,1 side 0b00 // Shift out bit on falling SCK
#     jmp x-- ll side 0b01 // Toggle SCK to high
#   out pins,1 side 0b10   // Final bit of left ch., WS to high!
#   set x,14   side 0b11   // Right ch. start (WS high, SCK high)
#   rl:                    // Right loop
#     out pins,1 side 0b10 // Shift out bit on falling SCK
#     jmp x-- rl side 0b11 // Toggle SCK to high
#   out pins,1 side 0b00   // Final bit of right ch., WS to low!



        .section .txt              # Switch back to text, always do this to avoid errors!
        .balign 4

