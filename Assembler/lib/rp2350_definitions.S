
### rp2350_definitions.S
### weigu.lu
### Here we collect RP2350 register definitions, offsets, macros, masks  etc.
### Calculated atomic addresses end with _X (XOR), _S (SET) or _C (CLR)
### Bit numbers start with (B_). Masks or values start with M_.

#include "rp2350_macros.S"

         /* Subroutine parameter definitions */
        .equ NOPULL,            0               # disable PU and PD
        .equ PULLUP,            1               # Enable Pull Up resistor
        .equ PULLDOWN,          2               # Enable Pull Down resistor
        .equ EDGE_LOW,          0               # GPIO interrrupt edge high to low
        .equ EDGE_HIGH,         1               # GPIO interrrupt edge low to high

         /* Atomic Offsets */
        .equ A_XOR,             0x1000          # atomic offset bitmask XOR (toggle)
        .equ A_SET,             0x2000          # atomic offset bitmask OR (set)
        .equ A_CLR,             0x3000          # atomic offset bitmask AND (clear)

/****** Core-local Control and Status registers (CSR) ******/
        /*** For these register you have to use dedicated CSR instructions!
             You cannot access CSRs with load or store instructions. ***/
        .equ MSTATUS,           0x300           # Machine STATUS register
        .equ MIE,               0x304           # Machine Interrupt Enable register
        .equ MTVEC,             0x305           # Machine trap handler base address
        .equ MEPC,              0x341           # Machine exception program counter
        .equ MCAUSE,            0x342           # Machine trap cause.
        .equ MIP,               0x344           # Machine interrupt pending
        .equ MEIEA,             0xbe0           # External interrupt enable array
        .equ MEIPA,             0xbe1           # External interrupt pending array
        .equ MEIFA,             0xbe2           # External interrupt force array
        .equ MEIPRA,            0xbe3           # External interrupt priority array
        .equ MEINEXT,           0xbe4           # Get next external interrupt
        .equ MEICONTEXT,        0xbe5           # External interrupt context register
        .equ McoreID,           0xf14           # Hardware thread ID

        .equ   B_MSTATUS_MIE,           3       # Interrupt Enable globally
        .equ   B_MIE_MSIE,              3       # Software Interrupt Enable
        .equ   B_MIE_MTIE,              7       # RISC-V platform Timer Int. Enable
        .equ   B_MIE_MEIE,              11      # External Interrupt Enable
        .equ   B_MIP_MSIP,              3       # Software Interrupt Pending
        .equ   B_MIP_MTIP,              7       # Timer Interrupt Pending
        .equ   B_MIP_MEIP,              11      # External Interrupt Pending

        .equ   M_MEIEA_TIMER0_IRQ_0,    0x00010000 # 0 for TIMER0_IRQ_0
        .equ   M_MEIEA_TIMER0_IRQ_1,    0x00020000 # 1 for TIMER0_IRQ_1
        .equ   M_MEIEA_TIMER0_IRQ_2,    0x00040000 # 2 for TIMER0_IRQ_2
        .equ   M_MEIEA_TIMER0_IRQ_3,    0x00080000 # 3 for TIMER0_IRQ_3
        .equ   M_MEIEA_TIMER1_IRQ_0,    0x00100000 # 4 for TIMER1_IRQ_0
        .equ   M_MEIEA_TIMER1_IRQ_1,    0x00200000 # 5 for TIMER1_IRQ_1
        .equ   M_MEIEA_TIMER1_IRQ_2,    0x00400000 # 6 for TIMER1_IRQ_2
        .equ   M_MEIEA_TIMER1_IRQ_3,    0x00800000 # 7 for TIMER1_IRQ_3
        .equ   M_MEIEA_IO_IRQ_BANK0,    0x00200001 # 21 for IO_IRQ_BANK0
        .equ   M_MEIEA_UART0_IRQ,       0x00020002 # 33 for UART0_IRQ
        .equ   M_MEIEA_UART1_IRQ,       0x00040002 # 34 for UART1_IRQ


/****** SIO registers at base address (0xd00000000) no atomic access! ******/
        .equ SIO_BASE,          0xd0000000      # SIO (Single-Cycle I/O) Base Address
        .equ SIO_CPUID,         SIO_BASE        # Processor core identifier
        .equ GPIO_IN,           SIO_BASE + 0x004 # GPIO input
        .equ GPIO_OUT,          SIO_BASE + 0x010 # GPIO output
        .equ GPIO_OUT_SET,      SIO_BASE + 0x018 # GPIO output SET (atomic)
        .equ GPIO_OUT_CLR,      SIO_BASE + 0x020 # GPIO output CLR (atomic)
        .equ GPIO_OUT_XOR,      SIO_BASE + 0x028 # GPIO output XOR  (atomic)
        .equ GPIO_OE,           SIO_BASE + 0x030 # GPIO output enable
        .equ GPIO_OE_SET,       SIO_BASE + 0x038 # GPIO output enable (atomic SET)
        .equ GPIO_OE_CLR,       SIO_BASE + 0x040 # GPIO input enable (atomic CLR)
        .equ SIO_FIFO_ST,       SIO_BASE + 0x050 # Status register for inter-core FIFOs
        .equ SIO_FIFO_WR,       SIO_BASE + 0x054 # Write access to this core’s TX FIFO
        .equ SIO_FIFO_RD,       SIO_BASE + 0x058 # Read access to this core’s RX FIFO
        .equ SIO_DOORBELL_OUT_SET, SIO_BASE + 0x180 # Doorbell reg. 8 bit for 8 doorbells
        .equ SIO_DOORBELL_OUT_CLR, SIO_BASE + 0x184 # Write to clear
        .equ SIO_DOORBELL_IN_SET, SIO_BASE + 0x188 # Doorbell reg. 8 bit for 8 doorbells
        .equ SIO_DOORBELL_IN_CLR, SIO_BASE + 0x18c # Write to clear
        .equ MTIME_CTRL,        SIO_BASE + 0x1a4 # MTIME control
        .equ MTIME,             SIO_BASE + 0x1b0 # MTIME time reg. low
        .equ MTIMEH,            SIO_BASE + 0x1b4 # MTIME time reg. high
        .equ MTIMECMP,          SIO_BASE + 0x1b8 # MTIME time compare reg.
        .equ MTIMECMPH,         SIO_BASE + 0x1bc # MTIME time compare reg. high
        .equ   B_MTIME_CTRL_EN,         0        # MTIME_CTRL Enable timer bit
        .equ   B_MTIME_CTRL_FULLSPEED,  1        # MTIME_CTRL Full speed bit
        .equ   M_SIO_FIFO_ST_VLD,       0x1      # VLD Flag: In FIFO contains data
        .equ   M_SIO_FIFO_ST_RDY,       0x2      # RDY Flag: Out FIFO can take more data
        .equ   M_SIO_FIFO_ST_WOF,       0x4      # Flag ROE: IN FIFO was read while empty
        .equ   M_SIO_FIFO_ST_ROE,       0x8      # Flag WOF: OUT FIFO written while full
        .equ   M_SIO_DOORBELL0,         0x01     # DOORBELL0 mask
        .equ   M_SIO_DOORBELL1,         0x02     # DOORBELL1 mask
        .equ   M_SIO_DOORBELL2,         0x04     # DOORBELL2 mask
        .equ   M_SIO_DOORBELL3,         0x08     # DOORBELL3 mask
        .equ   M_SIO_DOORBELL4,         0x10     # DOORBELL4 mask
        .equ   M_SIO_DOORBELL5,         0x20     # DOORBELL5 mask
        .equ   M_SIO_DOORBELL6,         0x40     # DOORBELL6 mask
        .equ   M_SIO_DOORBELL7,         0x80     # DOORBELL7 mask

/****** APB registers ******/

        /*** CLOCKS_BASE register (0x40010000) ***/
        .equ CLOCKS_BASE,       0x40010000      # CLOCKS_BASE
        .equ CLOCKS_BASE_S,     0x40010000 + A_SET # CLOCKS_BASE SET
        .equ CLOCKS_BASE_C,     0x40010000 + A_CLR # CLOCKS_BASE CLR
        .equ CLK_GPOUT1_CTRL,   CLOCKS_BASE + 0x0c # CLK_GPOUT1_CTRL
        .equ CLK_GPOUT1_CTRL_S, CLOCKS_BASE_S + 0x0c # CLK_GPOUT1_CTRL SET
        .equ CLK_GPOUT1_CTRL_C, CLOCKS_BASE_C + 0x0c # CLK_GPOUT1_CTRL CLR
        .equ CLK_REF_CTRL,      CLOCKS_BASE + 0x30 # CLK_REF_CTRL
        .equ CLK_SYS_CTRL,      CLOCKS_BASE + 0x3c # CLK_SYS_CTRL
        .equ CLK_SYS_CTRL_S,    CLOCKS_BASE_S + 0x3c # CLK_SYS_CTRL SET
        .equ CLK_SYS_CTRL_C,    CLOCKS_BASE_C + 0x3c # CLK_SYS_CTRL CLR
        .equ CLK_PERI_CTRL_S,   CLOCKS_BASE_S + 0x48 # CLK_PERI_CTRL SET
        .equ CLK_PERI_CTRL_C,   CLOCKS_BASE_C + 0x48 # CLK_PERI_CTRL CLR
        .equ CLK_PERI_DIV,      CLOCKS_BASE + 0x4c # CLK_PERI_DIV
        .equ CLK_USB_CTRL,      CLOCKS_BASE + 0x60 # CLK_USB_CTRL
        .equ CLK_ADC_CTRL_S,    CLOCKS_BASE_S + 0x6c # CLK_ADC_CTRL SET
        .equ CLK_ADC_CTRL_C,    CLOCKS_BASE_C + 0x6c # CLK_ADC_CTRL CLR
        .equ CLK_ADC_DIV_S,     CLOCKS_BASE + 0x70 # CLK_ADC_DIV
        .equ   M_CLK_GPOUT1_CTRL_CLKSRC_PLL_SYS, 0x00 # CLKSRC_PLL_SYS
        .equ   M_CLK_GPOUT1_CTRL_CLKSRC_PLL_USB, 0x03 # CLKSRC_PLL_USB
        .equ   M_CLK_GPOUT1_CTRL_CLK_SYS, 0x8   # CLK_SYS
        .equ   M_CLK_GPOUT1_CTRL_CLK_USB, 0x9   # CLK_USB
        .equ   M_CLK_GPOUT1_CTRL_CLK_ADC, 0xa   # CLK_ADC
        .equ   M_CLK_GPOUT1_CTRL_CLK_REF, 0xb   # CLK_REF
        .equ   M_CLK_GPOUT1_CTRL_CLK_PERI, 0xc  # CLK_PERI
        .equ   M_CLK_REF_CTRL_XOSC_CLKSRC,0x2   # XOSC_CLKSRC
        .equ   B_CLK_SYS_CTRL_SRC,      0       # SRC
        .equ   B_CLK_SYS_CTRL_AUXSRC,   5       # AUCSRC
        .equ   M_CLK_SYS_CTRL_CLK_REF,  0x0     # CLK_REF
        .equ   M_CLK_SYS_CTRL_CLKSRC_CLK_SYS_AUX, 0x1 # CLKSRC_CLK_SYS_AUX
        .equ   M_CLK_USB_CTRL_CLKSRC_PLL_USB, 0x0 # CLKSRC_PLL_USB
        .equ   B_CLK_USB_CTRL_EN,       11      # Enable USB clock generator
        .equ   M_CLK_PERI_CTRL_CLKSRC_PLL_SYS, 0x20 # Peri clk to 1 CLKSRC_PLL_SYS (5:7)
        .equ   M_CLK_PERI_CTRL_CLKSRC_PLL_USB, 0x40 # Peri clk to 2 CLKSRC_PLL_USB (5:7)
        .equ   B_CLK_PERI_CTRL_EN,      11      # Enable PERI clock generator
        .equ   M_CLK_ADC_CTRL_CLKSRC_PLL_USB, 0x00 # ADC clk to CLKSRC_PLL_USB (5:7)
        .equ   B_CLK_ADC_CTRL_EN,       11      # Enable ADC clock generator

        /*** RESTES_BASE register (0x40020000) ***/
        .equ RESETS_BASE,       0x40020000      # Base Address for subsystem resets
        .equ RESET,             RESETS_BASE     # RESET
        .equ RESET_S,           RESETS_BASE + A_SET # RESET SET
        .equ RESET_C,           RESETS_BASE + A_CLR # RESET CLR
        .equ RESET_DONE,        RESETS_BASE + 0x08 # RESET_DONE ro, same bits as RESET
        .equ   B_RESET_ADC,             0
        .equ   B_RESET_BUSCTRL,         1
        .equ   B_RESET_DMA,             2
        .equ   B_RESET_HSTX,            3
        .equ   B_RESET_I2C0,            4
        .equ   B_RESET_I2C1,            5
        .equ   B_RESET_IO_BANK0,        6
        .equ   B_RESET_IO_QSPI,         7
        .equ   B_RESET_JTAG,            8
        .equ   B_RESET_PADS_BANK0,      9
        .equ   B_RESET_PADS_QSPI,       10
        .equ   B_RESET_PIO0,            11
        .equ   B_RESET_PIO1,            12
        .equ   B_RESET_PIO2,            13
        .equ   B_RESET_PLL_SYS,         14
        .equ   B_RESET_PLL_USB,         15
        .equ   B_RESET_PWM,             16
        .equ   B_RESET_SHA256,          17
        .equ   B_RESET_SPI0,            18
        .equ   B_RESET_SPI1,            19
        .equ   B_RESET_SYSCFG,          20
        .equ   B_RESET_SYSINFO,         21
        .equ   B_RESET_TBMAN,           22
        .equ   B_RESET_TIMER0,          23
        .equ   B_RESET_TIMER1,          24
        .equ   B_RESET_TRNG,            25
        .equ   B_RESET_UART0,           26
        .equ   B_RESET_UART1,           27
        .equ   B_RESET_USBCTRL,         28

        /*** IO_BANK0_BASE register (0x40028000) ***/
        /* The offset of the CTRL and STATUS register for every GPIO is calculated */
        .equ IO_BANK0_BASE,     0x40028000      # IO Bank0 Base Address
        .equ IO_BANK0_BASE_S,   IO_BANK0_BASE + A_SET # IO Bank0 base atomic SET
        .equ IO_BANK0_BASE_C,   IO_BANK0_BASE + A_CLR # IO Bank0 base atomic CLR
        .equ IRQSUM_P0_S0,      IO_BANK0_BASE + 0x200
        .equ GPIO_INTR0,        IO_BANK0_BASE + 0x230 # Raw Interrupts GPIO0-GPIO07
        .equ PROC0_INTE0,       IO_BANK0_BASE + 0x248 # INT Enable P0 GPIO0-GPIO07
        .equ PROC0_INTE0_S,     IO_BANK0_BASE_S + 0x248 # INT Enable P0 GPIO0-GPIO07
        .equ PROC0_INTE0_C,     IO_BANK0_BASE_C + 0x248 # INT Disable P0 GPIO0-GPIO07
        .equ PROC0_INTS0,       IO_BANK0_BASE + 0x278 # INT Status P0 GPIO0-GPIO07

        .equ   M_GPIO_CTRL_FUNCSEL_UART,2       # GPIO_CTRL FUNCSEL: UART
        .equ   M_GPIO_CTRL_FUNCSEL_PWM, 4       # GPIO_CTRL FUNCSEL: PWM
        .equ   M_GPIO_CTRL_FUNCSEL_SIO, 5       # GPIO_CTRL FUNCSEL: SIO
        .equ   M_GPIO_CTRL_FUNCSEL_PIO0,6       # GPIO_CTRL FUNCSEL: PIO0
        .equ   M_GPIO_CTRL_FUNCSEL_PIO1,7       # GPIO_CTRL FUNCSEL: PIO1
        .equ   M_GPIO_CTRL_FUNCSEL_PIO2,8       # GPIO_CTRL FUNCSEL: PIO2
        .equ   M_GPIO_CTRL_FUNCSEL_NULL,0x1F    # GPIO_CTRL FUNCSEL: NULL
        .equ   M_GPIO_CTRL_OEOVER_NORMAL,0      # GPIO_CTRL OEOVER NORMAL
        .equ   M_GPIO_CTRL_OEOVER_INVERT,1      # GPIO_CTRL OEOVER INVERT
        .equ   M_GPIO_CTRL_OEOVER_DISABLE,2     # GPIO_CTRL OEOVER DISABLE
        .equ   M_GPIO_CTRL_OEOVER_ENABLE,3      # GPIO_CTRL OEOVER ENABLE
        .equ   M_GPIO15_CTRL_FUNCSEL_CLOCKS_GPOUT_1,9
        .equ   B_GPIO13_INT_EDGE_LOW,   22
        .equ   B_GPIO14_INT_EDGE_LOW,   26

        /*** PADS_BANK0_BASE register (0x40038000) ***/
        /* The offset of the PADS register for every GPIO is calculated */
        .equ PADS_BANK0_BASE,   0x40038000      # User bank Pad control base
        .equ PADS_BANK0_BASE_X, PADS_BANK0_BASE + A_XOR # Pad Control base atomic XOR
        .equ PADS_BANK0_BASE_S, PADS_BANK0_BASE + A_SET # Pad Control base atomic SET
        .equ PADS_BANK0_BASE_C, PADS_BANK0_BASE + A_CLR # Pad Control base atomic CLR
        .equ   B_PAD_PDE,               2       # Pull Down Enable
        .equ   B_PAD_PUE,               3       # Pull Up Enable
        .equ   B_PAD_DRIVE0,            4       # DRIVE 4:5 00=2mA 01= 4mA 10 = 8mA
        .equ   B_PAD_DRIVE1,            5       # DRIVE 4:5 00=2mA 01= 4mA 10 = 8mA
        .equ   B_PAD_IE,                6       # Input Enable
        .equ   B_PAD_OD,                7       # Output Disable
        .equ   B_PAD_ISO,               8       # Pad ISOlation control
        .equ   M_DRIVE_2mA,             0       # DRIVE 0 = 2mA
        .equ   M_DRIVE_4mA,             1       # DRIVE 1 = 4mA
        .equ   M_DRIVE_8mA,             2       # DRIVE 2 = 8mA
        .equ   M_DRIVE_12mA,            3       # DRIVE 3 = 12mA


        /*** XOSC_BASE register (0x40048000) ***/
        .equ XOSC_BASE,         0x40048000      # XOSC BASE
        .equ XOSC_CTRL,         XOSC_BASE + 0x00 # XOSC CTRL Register
        .equ XOSC_STATUS,       XOSC_BASE + 0x04 # XOSC STATUS Register
        .equ XOSC_STARTUP,      XOSC_BASE + 0x0c # XOSC startup delay
        .equ   M_XOSC_STARTUP_DELAY,    0xc4     # Default after Reset
        .equ   M_XOSC_CTRL_ENABLE,      0xfab    # Bit 12-23 0xfab: Enable XOSC
        .equ   M_XOSC_CTRL_FREQ_RANGE,  0xaa0    # 1-15 MHz crystal (for 12 MHz)
        .equ   B_XOSC_STATUS_STABLE,    31       # Bit 31: XOSC stable

        /*** PLL_SYS_BASE register (0x40050000) ***/
        .equ PLL_SYS_BASE,      0x40050000
        .equ PLL_SYS_BASE_C,    PLL_SYS_BASE + A_CLR
        .equ PLL_SYS_CS,        PLL_SYS_BASE    # PLL Control and Status (lock check)
        .equ PLL_SYS_PWR,       PLL_SYS_BASE + 0x04 # PLL Power Control
        .equ PLL_SYS_PWR_C,     PLL_SYS_BASE_C + 0x04 # PLL Power Control
        .equ PLL_SYS_FBDIV_INT, PLL_SYS_BASE + 0x08
        .equ PLL_SYS_PRIM,      PLL_SYS_BASE + 0x0c
        .equ   B_PLL_SYS_PWR_PD,        0       # PD PLL powerDown
        .equ   B_PLL_SYS_PWR_VCOPD,     5       # VCOPD PLL VCO powerDown
        .equ   B_PLL_SYS_PWR_POSTDIVPD, 3       # Mask for PWR: POSTDIVPD bit 3
        .equ   M_PLL_SYS_FBDIV_INT,     125     # 150MHz = 12MHz/1 * 125/5/2, FBD = 125
        .equ   M_PLL_SYS_FBDIV_INT_147_6, 123   # 147.6MHz = 12MHz/1*123/5/2, FBD = 123
        .equ   M_PLL_SYS_FBDIV_INT_172, 129     # 172MHz = 12MHz/1*129/3/3, FBD = 129
        .equ   M_PLL_SYS_FBDIV_INT_196_5, 131   # 196.5MHz = 12MHz/1*131/4/2, FBD = 131
        .equ   M_PLL_SYS_FBDIV_INT_246, 123     # 246MHz = 12MHz/1*123/6/1, FBD = 123
        .equ   M_PLL_SYS_FBDIV_INT_295_2, 123   # 295.2MHz = 12MHz/1*123/5/1, FBD = 123
        .equ   M_PLL_SYS_PDIV1,         5       # Pre-divider 1 (150MHz)
        .equ   M_PLL_SYS_PDIV1_147_,    5       # Pre-divider 1 (147.456MHz)
        .equ   M_PLL_SYS_PDIV1_172,     3       # Pre-divider 1 (172MHz)
        .equ   M_PLL_SYS_PDIV1_196_5,   4       # Pre-divider 1 (295.2MHz)
        .equ   M_PLL_SYS_PDIV1_246,     6       # Pre-divider 1 (295.2MHz)
        .equ   M_PLL_SYS_PDIV1_295_2,   5       # Pre-divider 1 (295.2MHz)
        .equ   M_PLL_SYS_PDIV2,         2       # Post-divider 2 (150MHz)
        .equ   M_PLL_SYS_PDIV2_147_,    2       # Post-divider 2 (147.456MHz)
        .equ   M_PLL_SYS_PDIV2_172,     3       # Post-divider 2 (172MHz)
        .equ   M_PLL_SYS_PDIV2_196_5,   2       # Post-divider 2 (147.456MHz)
        .equ   M_PLL_SYS_PDIV2_246,     1       # Post-divider 2 (147.456MHz)
        .equ   M_PLL_SYS_PDIV2_295_2,   1       # Post-divider 2 (295.2MHz)
        .equ   B_PLL_SYS_CS_LOCK,       31      # PLL lock bit (bit 31)

        /*** PLL_USB_BASE register (0x40058000) ***/
        .equ PLL_USB_BASE,      0x40058000
        .equ PLL_USB_BASE_C,    PLL_USB_BASE + A_CLR
        .equ PLL_USB_CS,        PLL_USB_BASE    # PLL Control and Status (lock check)
        .equ PLL_USB_PWR,       PLL_USB_BASE + 0x04 # PLL Power Control
        .equ PLL_USB_PWR_C,     PLL_USB_BASE_C + 0x04 # PLL Power Control
        .equ PLL_USB_FBDIV_INT, PLL_USB_BASE + 0x08
        .equ PLL_USB_PRIM,      PLL_USB_BASE + 0x0c
        .equ   B_PLL_USB_PWR_PD,        0       # PD PLL powerDown
        .equ   B_PLL_USB_PWR_VCOPD,     5       # VCOPD PLL VCO powerDown
        .equ   B_PLL_USB_PWR_POSTDIVPD, 3       # Mask for PWR: POSTDIVPD bit 3
        .equ   M_PLL_USB_FBDIV_INT,     100     # 48MHz = 12MHz/1 * 100/5/5 FBD = 100
        .equ   M_PLL_USB_PDIV1,         5       # Pre-divider 1
        .equ   M_PLL_USB_PDIV2,         5       # Post-divider 2
        .equ   B_PLL_USB_CS_LOCK,       31      # PLL lock bit (bit 31)

        /*** UART0_BASE register (0x40070000) ***/
        .equ UART0_BASE,        0x40070000      # UART0 Base reg.
        .equ UART0_BASE_S,      UART0_BASE + A_SET
        .equ UART0_BASE_C,      UART0_BASE + A_CLR
        .equ UART0_DR,          UART0_BASE      # UART0 Data reg.
        .equ UART0_FR,          UART0_BASE + 0x18 # UART0 Flag reg.
        .equ UART0_IBRD,        UART0_BASE + 0x24 # UART0 Bitrate Integer (16 bit)
        .equ UART0_FBRD,        UART0_BASE + 0x28 # UART0 Bitrate Float (6 bit)
        .equ UART0_LCR_H_S,     UART0_BASE_S + 0x2c # UART0 Line Ctrl (Format) SET
        .equ UART0_LCR_H_C,     UART0_BASE_C + 0x2c # UART0 Line Ctrl (Format) CLR
        .equ UART0_CR_S,        UART0_BASE_S + 0x30 # UART0 Control SET
        .equ UART0_IFLS,        UART0_BASE + 0x34 # UART0 Interrupt FIFO Level Sel.
        .equ UART0_IMSC,        UART0_BASE + 0x38 # UART0 Interrupt Mask reg.
        .equ UART0_IMSC_S,      UART0_BASE_S + 0x38 # UART0 Interrupt Mask SET
        .equ UART0_IMSC_C,      UART0_BASE_C + 0x38 # UART0 Interrupt Mask CLR
        .equ UART0_MIS,         UART0_BASE + 0x40 # UART0 Masked Interrupt Status reg.
        .equ   M_UART0_TX_PIN,          0
        .equ   M_UART0_RX_PIN,          1
        .equ   M_UART_IBAUD_31250,      96      # MIDI
        .equ   M_UART_FBAUD_31250,      0       #
        .equ   M_UART_IBAUD_115200,     26      # Integer(48000000/16/Baudrate)
        .equ   M_UART_FBAUD_115200,     3       # Remainder(48000000/16/Baudrate)*64
        .equ   M_UART_IBAUD_1M,         3       #
        .equ   M_UART_FBAUD_1M,         0       #
        .equ   M_UART_IBAUD_3M,         1       #
        .equ   M_UART_FBAUD_3M,         0       #
        .equ   M_UART_LCR_H_8_BIT,      0b11    # WLEN = 0b11 8 Bit (8N1)
        .equ   B_UART_LCR_H_FEN,        4       # Bit 4 Enable FIFOs
        .equ   B_UART_CR_UARTEN,        0       # Enable UART
        .equ   B_UART_CR_TXE,           8       # Enable TX
        .equ   B_UART_CR_RXE,           9       # Enable RX
        .equ   B_UART_TXFF,             5       # TX FIFO full mask (bit 5)
        .equ   B_UART_RXFE,             4       # RX FIFO empty mask (bit 4)
        .equ   M_UART_TERM_BR,          16      # Terminal: Bytes in a row
        .equ   M_UART_TERM_HR,          16      # Terminal: Halfwords (16 bit) / row
        .equ   M_UART_TERM_WR,          8       # Terminal: Words (32 bit) / row
        .equ   M_UART_TERM_LB,          448     # Terminal: Memory_B bytes to display
        .equ   M_UART_TERM_LH,          895     # Terminal: Memory_H bytes to display
        .equ   M_UART_TERM_LW,          895     # Terminal: Memory_W bytes to display
        .equ   B_UART_RXIM,             4       # UARTRXINTR
        .equ   B_UART_TXIM,             5       # UARTTXINTR


        /*** UART1_BASE register (0x40078000) ***/
        .equ UART1_BASE,        0x40078000        # UART1 Base reg.
        .equ UART1_BASE_S,      UART1_BASE + A_SET
        .equ UART1_BASE_C,      UART1_BASE + A_CLR
        .equ UART1_DR,          UART1_BASE        # UART1 Data reg.
        .equ UART1_FR,          UART1_BASE + 0x18 # UART1 Flag reg.
        .equ UART1_IBRD,        UART1_BASE + 0x24 # UART1 Bitrate Integer (16 bit)
        .equ UART1_FBRD,        UART1_BASE + 0x28 # UART1 Bitrate Float (6 bit)
        .equ UART1_LCR_H_S,     UART1_BASE_S + 0x2c # UART1 Line Ctrl (format) SET
        .equ UART1_LCR_H_C,     UART1_BASE_C + 0x2c # UART1 Line Ctrl (format) CLR
        .equ UART1_CR_S,        UART1_BASE_S + 0x30 # UART1 Control SET
        .equ UART1_IFLS,        UART1_BASE + 0x34 # UART1 Interrupt FIFO Level Sel.
        .equ UART1_IMSC,        UART1_BASE + 0x38 # UART1 Interrupt Mask reg.
        .equ UART1_IMSC_S,      UART1_BASE_S + 0x38 # UART1 Interrupt Mask SET
        .equ UART1_IMSC_C,      UART1_BASE_C + 0x38 # UART1 Interrupt Mask CLR
        .equ UART1_MIS,         UART1_BASE + 0x40 # UART1 Masked Interrupt Status reg.
        .equ   M_UART1_TX_PIN,          4
        .equ   M_UART1_RX_PIN,          5

        /*** ADC_BASE register (0x400a0000) ***/
        .equ ADC_BASE,          0x400a0000      # ADC Base reg.
        .equ ADC_BASE_S,        ADC_BASE + A_SET
        .equ ADC_BASE_C,        ADC_BASE + A_CLR
        .equ ADC_CS,            ADC_BASE        # ADC Control and Status
        .equ ADC_CS_S,          ADC_BASE_S      # ADC Control and Status SET
        .equ ADC_CS_C,          ADC_BASE_C      # ADC Control and Status CLR
        .equ ADC_RESULT,        ADC_BASE + 0x04 # Result register (12 bit)
        .equ ADC_DIV,           ADC_BASE + 0x10 # ADC divider Periods=1+INT+FRAC/256
        .equ   B_ADC_CS_EN,             0       # Power ADC and enable ADC clock
        .equ   B_ADC_CS_TS_EN,          1       # Power on temperature sensor
        .equ   B_ADC_CS_START_ONCE,     2       # Start a single conversion
        .equ   B_ADC_CS_START_MANY,     3       # Start free running mode
        .equ   B_ADC_CS_READY,          8       # 1 if ADC ready for a new conversion
        .equ   B_ADC_CS_AINSEL_0,       12      # Select analog mux input (3 bit)
        .equ   M_ADC_RESULT,            0x0FFF  # Masc as ADC has only 12 bit
        # Set 2350A to 1 unless using 2350B which uses different GPIOs (40-48)
        .equ PICO_RP2350A,              1       # Pico2 has RP2350A
.if PICO_RP2350A
        .equ NUM_ADC_CHANNELS,          5
        .equ ADC_BASE_GPIO,             26
.else
        .equ NUM_ADC_CHANNELS,          9
        .equ ADC_BASE_GPIO,             40
.endif

        /*** PWM_BASE register (0x400a8000) ***/
        /* The offset of the 5 register per slice is calculated by the GPIO number */
        .equ PWM_BASE,          0x400a8000      # PWM Base reg.
        .equ PWM_BASE_S,        PWM_BASE + A_SET
        .equ PWM_BASE_C,        PWM_BASE + A_CLR
        .equ PWM_EN_S,          PWM_BASE_S + 0xf0
        .equ PWM_EN_C,          PWM_BASE_C + 0xf0
        .equ   M_OFFSET_CSR,            0x00    # Offset CHx_CSR (Control and Status)
        .equ   M_OFFSET_DIV,            0x04    # Offset CHx_DIV (Divider)
        .equ   M_OFFSET_CTR,            0x08    # Offset CHx_CTR (Direct access)
        .equ   M_OFFSET_CC,             0x0c    # Offset CHx_CC  (Counter compare)
        .equ   M_OFFSET_TOP,            0x10    # Offset CHx_TOP (Counter wrap)
        .equ   B_CHXCSR_EN,             0       # PWM enable bit

        /*** TIMER0_BASE register (0x400b0000) ***/
        .equ TIMER0_BASE,       0x400b0000      # TIMER0 Base reg.
        .equ TIMER0_BASE_S,     TIMER0_BASE + A_SET
        .equ TIMER0_BASE_C,     TIMER0_BASE + A_CLR
        .equ TIMER0_TIMEHW,     TIMER0_BASE + 0x00 # High Write word
        .equ TIMER0_TIMELW,     TIMER0_BASE + 0x04 # Low Write word
        .equ TIMER0_TIMEHR,     TIMER0_BASE + 0x08 # High Read word
        .equ TIMER0_TIMELR,     TIMER0_BASE + 0x0c # Low Read word
        .equ TIMER0_ALARM0,     TIMER0_BASE + 0x10 # Alarm 0
        .equ TIMER0_ALARM1,     TIMER0_BASE + 0x14 # Alarm 1
        .equ TIMER0_ALARM2,     TIMER0_BASE + 0x18 # Alarm 2
        .equ TIMER0_ALARM3,     TIMER0_BASE + 0x1c # Alarm 3
        .equ TIMER0_ARMED,      TIMER0_BASE + 0x20 # Alarm armed (4 bit)
        .equ TIMER0_TIMERAWH,   TIMER0_BASE + 0x24 # Raw Read High
        .equ TIMER0_TIMERAWL,   TIMER0_BASE + 0x28 # Raw Read Low
        .equ TIMER0_DBGPAUSE,   TIMER0_BASE + 0x2c # debug pause
        .equ TIMER0_PAUSE,      TIMER0_BASE + 0x30 # Pause timer (1 bit)
        .equ TIMER0_PAUSE_S,    TIMER0_BASE_S + 0x30 # Pause timer (1 bit)
        .equ TIMER0_PAUSE_C,    TIMER0_BASE_C + 0x30 # Pause timer (1 bit)
        .equ TIMER0_SOURCE,     TIMER0_BASE + 0x38 # Tick (1us) or CLK_SYS
        .equ TIMER0_INTE_S,     TIMER0_BASE_S + 0x40 # Interrupt enable SET
        .equ TIMER0_INTE_C,     TIMER0_BASE_C + 0x40 # Interrupt enable CLR

        .equ   B_TIMER_SOURCE_CLK_SYS,  0
        .equ   B_TIMER_PAUSE,           0

        /*** TIMER1_BASE register (0x400b8000) ***/
        .equ TIMER1_BASE,       0x400b8000      # TIMER1 Base reg.
        .equ TIMER1_BASE_S,     TIMER1_BASE + A_SET
        .equ TIMER1_BASE_C,     TIMER1_BASE + A_CLR
        .equ TIMER1_TIMEHW,     TIMER1_BASE + 0x00 # High Write word
        .equ TIMER1_TIMELW,     TIMER1_BASE + 0x04 # Low Write word
        .equ TIMER1_TIMEHR,     TIMER1_BASE + 0x08 # High Read word
        .equ TIMER1_TIMELR,     TIMER1_BASE + 0x0c # Low Read word
        .equ TIMER1_ALARM0,     TIMER1_BASE + 0x10 # Alarm 0
        .equ TIMER1_ALARM1,     TIMER1_BASE + 0x14 # Alarm 1
        .equ TIMER1_ALARM2,     TIMER1_BASE + 0x18 # Alarm 2
        .equ TIMER1_ALARM3,     TIMER1_BASE + 0x1c # Alarm 3
        .equ TIMER1_ARMED,      TIMER1_BASE + 0x20 # Alarm armed (4 bit)
        .equ TIMER1_TIMERAWH,   TIMER1_BASE + 0x24 # Raw Read High
        .equ TIMER1_TIMERAWL,   TIMER1_BASE + 0x28 # Raw Read Low
        .equ TIMER1_DBGPAUSE,   TIMER1_BASE + 0x2c # debug pause
        .equ TIMER1_PAUSE,      TIMER1_BASE + 0x30 # Pause timer (1 bit)
        .equ TIMER1_PAUSE_S,    TIMER1_BASE_S + 0x30 # Pause timer (1 bit)
        .equ TIMER1_PAUSE_C,    TIMER1_BASE_C + 0x30 # Pause timer (1 bit)
        .equ TIMER1_SOURCE,     TIMER1_BASE + 0x38 # Tick (1us) or CLK_SYS
        .equ TIMER1_INTE_S,     TIMER1_BASE_S + 0x40 # Interrupt enable SET
        .equ TIMER1_INTE_C,     TIMER1_BASE_C + 0x40 # Interrupt enable CLR

        /*** TICK_BASE register (0x40108000) ***/
        .equ TICK_BASE,         0x40108000      # TICK_BASE
        .equ TICK_BASE_S,       TICK_BASE + A_SET
        .equ TICK_BASE_C,       TICK_BASE + A_CLR
        .equ TICK_T0_CTRL,      TICK_BASE + 0x18
        .equ TICK_T0_CTRL_S,    TICK_BASE_S + 0x18
        .equ TICK_T0_CTRL_C,    TICK_BASE_C + 0x18
        .equ TICK_T0_CYCLES_S,  TICK_BASE_S + 0x1c
        .equ TICK_T0_COUNT,     TICK_BASE + 0x20
        .equ TICK_T1_CTRL,      TICK_BASE + 0x24
        .equ TICK_T1_CTRL_S,    TICK_BASE_S + 0x24
        .equ TICK_T1_CTRL_C,    TICK_BASE_C + 0x24
        .equ TICK_T1_CYCLES_S,  TICK_BASE_S + 0x28
        .equ TICK_T1_COUNT,     TICK_BASE + 0x2c
        .equ TICK_RPT_CTRL,     TICK_BASE + 0x3c
        .equ TICK_RPT_CTRL_S,   TICK_BASE_S + 0x3c
        .equ TICK_RPT_CTRL_C,   TICK_BASE_C + 0x3c
        .equ TICK_RPT_CYCLES_S, TICK_BASE_S + 0x40
        .equ TICK_RPT_COUNT,    TICK_BASE + 0x44
        .equ   B_TICK_ENABLE,           0

        /*** DMA_BASE register (0x50000000) ***/
        .equ DMA_BASE,          0x50000000      # DMA_BASE
        .equ DMA_BASE_S,        DMA_BASE + A_SET
        .equ DMA_BASE_C,        DMA_BASE + A_CLR
        .equ DMA_CH0_READ_ADDR, DMA_BASE
        .equ DMA_CH0_WRITE_ADDR, DMA_BASE + 0x004
        .equ DMA_CH0_TRANS_COUNT, DMA_BASE + 0x008
        .equ DMA_CH0_CTRL_TRIG, DMA_BASE + 0x00c
        .equ DMA_CH0_AL1_CTRL,  DMA_BASE + 0x010
        .equ DMA_CH0_AL1_CTRL_S, DMA_BASE_S + 0x010
        .equ DMA_CH0_AL1_CTRL_C, DMA_BASE_C + 0x010
        .equ DMA_CH0_AL1_READ_ADDR, DMA_BASE + 0x014
        .equ DMA_CH0_AL1_WRITE_ADDR, DMA_BASE + 0x018
        .equ DMA_CH0_AL1_TRANS_COUNT_TRIG, DMA_BASE + 0x01c
        .equ DMA_CH0_AL2_CTRL,  DMA_BASE + 0x020
        .equ DMA_CH0_AL2_TRANS_COUNT, DMA_BASE + 0x024
        .equ DMA_CH0_AL2_READ_ADDR, DMA_BASE + 0x028
        .equ DMA_CH0_AL2_WRITE_ADDR_TRIG, DMA_BASE + 0x02c
        .equ DMA_CH0_AL3_CTRL,  DMA_BASE + 0x030
        .equ DMA_CH0_AL3_WRITE_ADDR, DMA_BASE + 0x034
        .equ DMA_CH0_AL3_TRANS_COUNT, DMA_BASE + 0x038
        .equ DMA_CH0_AL3_READ_ADDR_TRIG, DMA_BASE + 0x03c
        .equ DMA_INTE0,         DMA_BASE + 0x404 # DMA Int0 enable register
        .equ DMA_INTE0_C,       DMA_BASE_C + 0x404 # Atomic clear INTE0
        .equ DMA_INTE0_S,       DMA_BASE_S + 0x404 # Atomic set INTE0
        .equ DMA_INTS0,         DMA_BASE + 0x40c # Status reg. write to ack.
        .equ   DREQ_PIO0_TX0,           0
        .equ   DREQ_PIO0_TX1,           1
        .equ   DREQ_PIO0_TX2,           2
        .equ   DREQ_PIO0_TX3,           3
        .equ   DREQ_PIO0_RX0,           4
        .equ   DREQ_PIO0_RX1,           5
        .equ   DREQ_PIO0_RX2,           6
        .equ   DREQ_PIO0_RX3,           7
        .equ   M_DREQ_PWM_WRAP0,        32
        .equ   M_DREQ_PWM_WRAP1,        33
        .equ   M_DREQ_PWM_WRAP2,        34
        .equ   M_DREQ_PWM_WRAP3,        35
        .equ   M_DREQ_PWM_WRAP4,        36
        .equ   M_DREQ_PWM_WRAP5,        37
        .equ   M_DREQ_PWM_WRAP6,        38
        .equ   M_DREQ_PWM_WRAP7,        39
        .equ   M_TREQ_PERMANENT,        63      # max. speed (0x3f)


        /*** PIO0_BASE register (0x50200000) ***/
        .equ PIO0_BASE,         0x50200000      # PIO0_BASE
        .equ PIO0_BASE_S,       PIO0_BASE + A_SET
        .equ PIO0_BASE_C,       PIO0_BASE + A_CLR
        .equ PIO0_CTRL,         PIO0_BASE
        .equ PIO0_CTRL_C,       PIO0_BASE_C
        .equ PIO0_CTRL_S,       PIO0_BASE_S
        .equ PIO0_TXF0,         PIO0_BASE + 0x10 # TX FIFO SM0 base
        .equ PIO0_RXF0,         PIO0_BASE + 0x20 # RX FIFO SM0 base
        .equ PIO0_INSTR_MEM0,   PIO0_BASE + 0x048 # Base, 32 instruction reg.! CLR
        .equ PIO0_INSTR_MEM0_C, PIO0_BASE_C + 0x048 # Base, 32 instruction reg.! CLR
        .equ PIO0_INSTR_MEM0_S, PIO0_BASE_S + 0x048 # Base, 32 instruction reg.! SET
        .equ PIO0_SM0_CLKDIV,   PIO0_BASE + 0x0c8 # SM0_CLKDIV, Base SM0, 6 reg., 4 SM
        .equ PIO0_SM0_CLKDIV_C, PIO0_BASE_C + 0x0c8 # SM0_CLKDIV, Base SM0 CLR
        .equ PIO0_SM0_CLKDIV_S, PIO0_BASE_S + 0x0c8 # SM0_CLKDIV, Base SM0 SET
        .equ PIO0_SM0_EXECCTRL, PIO0_BASE + 0x0cc # SM0_EXECCTRL (no reserved bits)
        .equ PIO0_SM0_SHIFTCTRL,PIO0_BASE + 0x0d0 # SM0_SHIFTCTRL
        .equ PIO0_SM0_SHIFTCTRL_C, PIO0_BASE_C + 0x0d0 # SM0_SHIFTCTRL CLR
        .equ PIO0_SM0_SHIFTCTRL_S, PIO0_BASE_S + 0x0d0 # SM0_SHIFTCTRL SET
        .equ PIO0_SM0_ADDR,     PIO0_BASE + 0x0d4 # SM0_ADDR (read only)
        .equ PIO0_SM0_INSTR,    PIO0_BASE + 0x0d8 # SM0_INSTR
        .equ PIO0_SM0_INSTR_C,  PIO0_BASE_C + 0x0d8 # SM0_INSTR CLR
        .equ PIO0_SM0_INSTR_S,  PIO0_BASE_S + 0x0d8 # SM0_INSTR SET
        .equ PIO0_SM0_PINCTRL,  PIO0_BASE + 0x0dc # SM0_PINCTRL (no reserved bits)


        /*** PIO1_BASE register (0x50300000) ***/
        /*** PIO2_BASE register (0x50400000) ***/
/****** AHB registers ******/

/****** External interrupts ******/
        .equ TIMER0_IRQ_0,          0           # TIMER 0
        .equ TIMER0_IRQ_1,          1
        .equ TIMER0_IRQ_2,          2
        .equ TIMER0_IRQ_3,          3
        .equ TIMER1_IRQ_0,          4           # TIMER 1
        .equ TIMER1_IRQ_1,          5
        .equ TIMER1_IRQ_2,          6
        .equ TIMER1_IRQ_3,          7
        .equ PWM_IRQ_WRAP_0,        8           # PWM
        .equ PWM_IRQ_WRAP_1,        9
        .equ DMA_IRQ_0,             10          # DMA
        .equ DMA_IRQ_1,             11
        .equ DMA_IRQ_2,             12
        .equ DMA_IRQ_3,             13
        .equ USBCTRL_IRQ,           14          # USB
        .equ PIO0_IRQ_0,            15          # PIO 0
        .equ PIO0_IRQ_1,            16
        .equ PIO1_IRQ_0,            17          # PIO 1
        .equ PIO1_IRQ_1,            18
        .equ PIO2_IRQ_0,            19          # PIO 2
        .equ PIO2_IRQ_1,            20
        .equ IO_IRQ_BANK0,          21          # IO BANK0 GPIOs
        .equ IO_IRQ_BANK0_NS,       22
        .equ IO_IRQ_QSPI,           23          # IO QSPI
        .equ IO_IRQ_QSPI_NS,        24
        .equ SIO_IRQ_FIFO,          25          # SIO
        .equ SIO_IRQ_BELL,          26
        .equ SIO_IRQ_FIFO_NS,       27
        .equ SIO_IRQ_BELL_NS,       28
        .equ SIO_IRQ_MTIMECMP,      29
        .equ CLOCKS_IRQ,            30          # CLOCKS
        .equ SPI0_IRQ,              31          # SPI 0
        .equ SPI1_IRQ,              32          # SPI 1
        .equ UART0_IRQ,             33          # UART 0
        .equ UART1_IRQ,             34          # UART 1
        .equ ADC_IRQ_FIFO,          35          # ADC
        .equ I2C0_IRQ,              36          # I2C 0
        .equ I2C1_IRQ,              37          # I2C 1
        .equ OTP_IRQ,               38          # OTP
        .equ TRNG_IRQ,              39          # TRNG
        .equ PROC0_IRQ_CTI,         40          # PROCESSOR 0
        .equ PROC1_IRQ_CTI,         41          # PROCESSOR 1
        .equ PLL_SYS_IRQ,           42          # PLL SYSTEM
        .equ PLL_USB_IRQ,           43          # PLL USB
        .equ POWMAN_IRQ_POW,        44          # POWMAN
        .equ POWMAN_IRQ_TIMER,      45
        .equ SPARE_IRQ_0,           46          # SPARE
        .equ SPARE_IRQ_1,           47
        .equ SPARE_IRQ_2,           48
        .equ SPARE_IRQ_3,           49
        .equ SPARE_IRQ_4,           50
        .equ SPARE_IRQ_5,           51
