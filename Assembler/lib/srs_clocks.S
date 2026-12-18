### srs_clocks.S
### weigu.lu
### Here all subroutines concerning clocks
###
### - init_clocks     - Call 5 clock subroutines
### - init_clocks_oc  - Call 5 clock subroutines with 3 parameter for overclocking
### - init_xosc       - Initialize the crystal oscillator
### - init_pll_sys    - Switch PLL SYS on for 150MHz
### - init_pll_sys_oc - Switch PLL SYS to system clock defined by FBDIV, PDIV1 and PDIV2
### - init_pll_usb    - Switch PLL USB on (48MHz)
### - init_peri_clk   - Initialize peripheral clock source with system clock and enable it
### - init_adc_clk    - Initialize ADC clock
### - clk_to_gpio15   - Redirect an auxiliary clock source to GPIO15

#include "rp2350_definitions.S"

        .section .text              # Code section
        .balign 4

/* Subroutine init_clocks
   No parameter
   Call 5 clock subroutines */
        .global init_clocks         # Make visible to linker
init_clocks:    m_push_ra
                jal init_xosc       # First, enable XOSC
                jal init_pll_sys    # Then the PLL
                jal init_pll_usb    # And PLL USB
                jal init_peri_clk   # And the peripheral clock
                jal init_adc_clk    # And the ADC clock
                m_pop_ra
                ret

/* Subroutine init_clocks_oc
   Parameter a0 = FBDIV
   Parameter a1 = PDIV1
   Parameter a2 = PDIV2
   Call 5 clock subroutines with 3 parameter for overclocking. */
        .global init_clocks_oc      # Make visible to linker
init_clocks_oc: m_push_ra
                jal init_xosc       # First, enable XOSC
                jal init_pll_sys_oc # Then the PLL with overclocking parameter
                jal init_pll_usb    # And PLL USB
                jal init_peri_clk   # And the peripheral clock
                jal init_adc_clk    # And the ADC clock
                m_pop_ra
                ret


/* Subroutine init_xosc
   No parameter
   Init the crystal oscillator
   Enable XOSC for 12MHz. Configure XOSC startup delay. Wait for XOSC to stabilize.
   Glitchless change ref clock from ROSC to XOSC and set system clock to reference
   clock. */
        .global init_xosc           # Make visible to linker
init_xosc:      m_push_ra_a1___a3
                # Enable XOSC for a 12 MHz crystal
                li a1, XOSC_CTRL    # Load address of XOSC_CTRL
                lw a2, 0(a1)        # Read current value of XOSC_CTRL
                li a3, 0xff000000   # Clear 24 bit (23:0)
                and a2, a2, a3
                li a3, M_XOSC_CTRL_ENABLE << 12  | M_XOSC_CTRL_FREQ_RANGE
                or a2, a2, a3
                sw a2, 0(a1)        # Enable XOSC
                # Configure XOSC startup delay (data sheet 8.2.4: 47 for 12MHz)
                li a1, XOSC_STARTUP
                lw a2, 0(a1)        # Read current value
                li a3, ~(0x3fff)    # Clear 14 bit (13:0)
                and a2, a2, a3
                ori a2, a2, M_XOSC_STARTUP_DELAY # we use default delay 0xc4 for 12MHz
                sw a2, 0(a1)
xosc_wait:      # Wait for XOSC to stabilize
                li a1, XOSC_STATUS
                lw a2, 0(a1)        # Read XOSC status
                li a3, 1 << B_XOSC_STATUS_STABLE
                and a2, a2, a3
                beqz a2, xosc_wait  # Wait until XOSC is stable
                # Glitchless change ref clock from ROSC to XOSC
                li a1, CLK_REF_CTRL
                lw a2, 0(a1)        # Read CLK_REF_CTRL
                andi a2, a2, ~0x3   # Clear bits 0 and 1
                ori a2, a2, M_CLK_REF_CTRL_XOSC_CLKSRC # SRC = XOSC_CLKSRC
                sw a2, 0(a1)        # Set reference without glitches to XOSC_CLKSRC
                # Set sys clock to ref clock witch runs now on XOSC
                li a1, CLK_SYS_CTRL_C
                li a2, 0x1
                sw a2, 0(a1)        # Select XOSC as clock source
                m_pop_ra_a1___a3
                ret

/* Subroutine init_pll_sys
   No parameter
   Switch PLL SYS on for 150MHz
   PLL formula: Fout = Fin/REFDIV * FBDIV/PDIV1/PDIV2 (Fin = 12MHz)
                150MHz = 12MHz/1 * 125/5/2
   Deassert Reset. Set FBDIV. Set PDIV 1 and 2. Power on PLL. Wait for PLL lock.
   Power post divider. # Switch to CLKSRC_CLK_SYS_AUX as clock source */
        .global init_pll_sys
init_pll_sys:   m_push_ra_a1___a4
                jal handle_reset_pll_sys
                # Set the feedback divider PLL_FBDIV_INT
                li a1, PLL_SYS_FBDIV_INT # Get address of PLL_FBDIV_INT
                lw a2, 0(a1)        # Read current value of PLL_FBDIV_INT
                li a3, ~0xfff       # Clear 12 bit (11:0)
                and a2, a2, a3
                ori a2, a2, M_PLL_SYS_FBDIV_INT # Set PLL FBDIV
                sw a2, 0(a1)        # Save value
                # Set the two post deviders
                li a1, PLL_SYS_PRIM # Get address of PLL_PRIM
                lw a2, 0(a1)        # Read current value of PLL_PRIM
                li a3, ~0x77000     # Clear bits 14:12 and 18:16
                and a2, a2, a3
                li a3, (M_PLL_SYS_PDIV1 << 16) | (M_PLL_SYS_PDIV2 << 12) # Set PDIV1/2
                or a2, a2, a3
                sw a2, 0(a1)        # Save value
                # Power on the PLL (clear PD (bit 0) and VCOPD (bit 5)
                li a4, PLL_SYS_PWR_C# Get address of PLL_PWR atomic clear
                li a2, (1 << B_PLL_SYS_PWR_VCOPD) | (1 << B_PLL_SYS_PWR_PD) # Power on
                sw a2, 0(a4)        # Save value
                # Wait for PLL to lock
                li a1, PLL_SYS_CS   # Get addr. of PLL Control and Status register
init_psl_wait:   lw a2, 0(a1)    # Read PLL_SYS_CS
                li a3, 1 << B_PLL_SYS_CS_LOCK # PLL lock bit (bit 31)
                and a2, a2, a3      # mask other bits
                beqz a2, init_psl_wait # Wait until PLL is ready
                # Power the PLL post divider
                li a2, 1 << B_PLL_SYS_PWR_POSTDIVPD # clear POSTDIVPD
                sw a2, 0(a4)        # Save value
                # Switch to CLKSRC_CLK_SYS_AUX as clock source
                li a1, CLK_SYS_CTRL_S # Get address of CLK_SYS_CTRL atomic set
                li a2, M_CLK_SYS_CTRL_CLKSRC_CLK_SYS_AUX #change to CLKSRC_CLK_SYS_AUX
                sw a2, 0(a1)        # Save value
                m_pop_ra_a1___a4
                ret

/* Subroutine init_pll_sys_oc
   Parameter a0 = FBDIV
   Parameter a1 = PDIV1
   Parameter a2 = PDIV2
   Switch PLL SYS to system clock defined by FBDIV, PDIV1 and PDIV2 (oc for overclock)
   PLL formula: Fout = Fin/REFDIV * FBDIV/PDIV1/PDIV2 (Fin = 12MHz)
                172MHz = 12MHz/1 * FBDIV/PDIV1/PDIV2
   Deassert Reset. Set FBDIV. Set PDIV 1 and 2. Power on PLL. Wait for PLL lock.
   Power post divider. # Switch to CLKSRC_CLK_SYS_AUX as clock source */
        .global init_pll_sys_oc
init_pll_sys_oc: m_push_ra_a0___a6
                jal handle_reset_pll_sys
                # Set the feedback divider PLL_FBDIV_INT
                li a3, PLL_SYS_FBDIV_INT # Get address of PLL_FBDIV_INT
                lw a4, 0(a3)        # Read current value of PLL_FBDIV_INT
                li a5, ~0xfff       # Clear 12 bit (11:0)
                and a4, a4, a5
                or a4, a4, a0       # Set PLL FBDIV
                sw a4, 0(a3)        # Save value
                # Set the two post deviders
                li a3, PLL_SYS_PRIM # Get address of PLL_PRIM
                lw a4, 0(a3)        # Read current value of PLL_PRIM
                li a5, ~0x77000     # Clear bits 14:12 and 18:16
                and a4, a4, a5
                li a0, 16
                sll a1, a1, a0      # PDIV1 << 16
                li a0, 12
                sll a2, a2, a0      # PDIV2 << 12
                or a5, a1, a2       # PDIV1 << 16 | PDIV2 << 12
                or a4, a4, a5
                sw a4, 0(a3)        # Save value
                # Power on the PLL (clear PD (bit 0) and VCOPD (bit 5)
                li a6, PLL_SYS_PWR_C# Get address of PLL_PWR atomic clear
                li a4, (1 << B_PLL_SYS_PWR_VCOPD) | (1 << B_PLL_SYS_PWR_PD) # Power on
                sw a4, 0(a6)        # Save value
                # Wait for PLL to lock
                li a3, PLL_SYS_CS   # Get addr. of PLL Control and Status register
init_psloc_wait: lw a4, 0(a3)    # Read PLL_SYS_CS
                li a5, 1 << B_PLL_SYS_CS_LOCK # PLL lock bit (bit 31)
                and a4, a4, a5      # mask other bits
                beqz a4, init_psloc_wait # Wait until PLL is ready
                # Power the PLL post divider
                li a4, 1 << B_PLL_SYS_PWR_POSTDIVPD # clear POSTDIVPD
                sw a4, 0(a6)        # Save value
                # Switch to CLKSRC_CLK_SYS_AUX as clock source
                li a3, CLK_SYS_CTRL_S # Get address of CLK_SYS_CTRL atomic set
                li a4, M_CLK_SYS_CTRL_CLKSRC_CLK_SYS_AUX #change to CLKSRC_CLK_SYS_AUX
                sw a4, 0(a3)        # Save value
                m_pop_ra_a0___a6
                ret

/* Subroutine init_pll_usb
   No parameter
   Switch PLL USB on (48MHz)
   PLL formula: Fout = Fin/REFDIV * FBDIV/PDIV1/PDIV2 (Fin = 12MHz)
                48MHz = 12MHz/1 * 100/5/5
   Deassert Reset. Set FBDIV. Set PDIV 1 and 2. Power on PLL. Wait for PLL lock.
   Power post divider. # Switch to CLKSRC_CLK_USB_AUX as clock source */
        .global init_pll_usb
init_pll_usb:   m_push_ra_a1___a4
                jal handle_reset_pll_usb
                # Set the feedback divider PLL_FBDIV_INT
                li a1, PLL_USB_FBDIV_INT # Get address of PLL_FBDIV_INT
                lw a2, 0(a1)        # Read current value of PLL_FBDIV_INT
                li a3, ~0xfff       # Clear 12 bit (11:0)
                and a2, a2, a3
                ori a2, a2, M_PLL_USB_FBDIV_INT # Set PLL FBDIV
                sw a2, 0(a1)        # Save value
                # Set the two post deviders
                li a1, PLL_USB_PRIM # Get address of PLL_PRIM
                lw a2, 0(a1)        # Read current value of PLL_PRIM
                li a3, ~0x77000     # Clear bits 14:12 and 18:16
                and a2, a2, a3
                li a3, (M_PLL_USB_PDIV2 << 12) | (M_PLL_USB_PDIV1 << 16) # Set PDIV1/2
                or a2, a2, a3
                sw a2, 0(a1)        # Save value
                # Power on the PLL (clear PD (bit 0) and VCOPD (bit 5)
                li a4, PLL_USB_PWR_C# Get address of PLL_PWR atomic clear
                li a2, (1 << B_PLL_SYS_PWR_VCOPD) | (1 << B_PLL_SYS_PWR_PD) # Power on
                sw a2, 0(a4)        # Save value
                # Wait for PLL to lock
                li a1, PLL_USB_CS   # Get addr. of PLL Control and Status register
pll_usb_lock_wait: lw a2, 0(a1)    # Read PLL_CS
                li a3, 1 << B_PLL_USB_CS_LOCK # PLL lock bit (bit 31)
                and a2, a2, a3      # mask other bits
                beqz a2, pll_usb_lock_wait # Wait until PLL is ready
                # Power the PLL post divider
                li a2, 1 << B_PLL_USB_PWR_POSTDIVPD # clear POSTDIVPD
                sw a2, 0(a4)        # Save value
                # Switch to CLKSRC_CLK_USB_AUX as clock source
                li a1, CLK_USB_CTRL # Get address of CLK_USB_CTRL
                lw a2, 0(a1)        # Read  value of CLK_USB_CTRL
                andi a2, a2, ~0xe0  # Clear bits of AUXSRC (7:5)
                ori a2, a2, M_CLK_USB_CTRL_CLKSRC_PLL_USB
                sw a2, 0(a1)        # Save changes
                # Start clock generator cleanly
                li a1, CLK_USB_CTRL # Load CLK_GPOUT1_CTRL_SET (atomic)
                li a2, 1 << B_CLK_USB_CTRL_EN # set bit to enable clock gen. cleanly
                sw a2, 0(a1)        # Save
                m_pop_ra_a1___a4
                ret

/* Subroutine init_peri_clk
   No parameter
   Init peripheral clock source with system clock and enable it. */
        .global init_peri_clk
init_peri_clk:  m_push_ra_a1_a2
                li a1, CLK_PERI_CTRL_C # Load address of CLK_PERI_CTRL_SET
                li a2, 0xFFFFFF1F
                sw a2, 0(a1)        # Clear atomic bits 5:7
                li a1, CLK_PERI_CTRL_S # Load address of CLK_PERI_CTRL_SET
                li a2, M_CLK_PERI_CTRL_CLKSRC_PLL_USB # set AUXSRC to USB clock (48MHz)
                sw a2, 0(a1)        # Set atomic
                li a2, 1 << B_CLK_PERI_CTRL_EN # set bit to enable clock gen. cleanly
                sw a2, 0(a1)        # Set atomic
                m_pop_ra_a1_a2
                ret

/* Subroutine init_adc_clk
   No parameter
   Set ADC clock to PLL USB (48MHz) and enable the ADC clock.
   We presume bits 5:7 are zero after reset. */
        .global init_adc_clk
init_adc_clk:   m_push_ra_a1_a2
                li a1, CLK_ADC_CTRL_C # Load address of CLK_PERI_CTRL_CLR
                li a2, 0xFFFFFF1F
                sw a2, 0(a1)        # Clear atomic bits 5:7
                li a1, CLK_ADC_CTRL_S # Load address of CLK_ADC_CTRL_SET
                li a2, M_CLK_ADC_CTRL_CLKSRC_PLL_USB
                sw a2, 0(a1)        # Set AUXSRC to PLL USB (48MHz) (atomic)
                li a2, 1 << B_CLK_ADC_CTRL_EN # set bit to enable clock gen. cleanly
                sw a2, 0(a1)        # Set atomic
                m_pop_ra_a1_a2
                ret

/* Subroutine clk_to_gpio15
   Parameter a0 = Clock source AUXSRC (e.g. CLK_GPOUT1_SYS, CLK_GPOUT1_ADC,
   CLK_GPOUT1_REF, CLK_GPOUT1_PERI).
   Redirect an auxiliary clock source to GPIO15 (clk_gpout1)
   Deassert the GPIO resets. Select the clock source, and enable the clock generator.
   Tell the multiplexer of GPIO15 to use function 9 (clk_gpout1) and clear isolation
   pad of GPIO15 */
        .global clk_to_gpio15
clk_to_gpio15:  m_push_ra_a0___a3
                jal handle_resets_gpio # Reset essential subsystem components
                # Select the auxiliary clock source (source in a0)
                li a2, CLK_GPOUT1_CTRL # Load address of CLK_GPOUT1_CTRL
                lw a3, 0(a2)        # Read  value of CLK_GPOUT1_CTRL
                andi a3, a3, ~0x1e0 # Clear bits of AUXSRC (8:5)
                slli a0, a0, 5      # Shift a0 << 5 (to bit 5)
                or a3,a3, a0        # Set bits of AUXSRC
                sw a3, 0(a2)        # Save changes
                # Start clock generator cleanly
                li a2, CLK_GPOUT1_CTRL_S # Load CLK_GPOUT1_CTRL_SET (atomic)
                li a3, 1 << 11      # Set bit 11 enable clock gen. cleanly
                sw a3, 0(a2)        # Save
                # Tell the multiplexer of GPIO15 to use function 9 (clk_gpout1)
                li a0, 15           # GPIO number
                li a1, M_GPIO15_CTRL_FUNCSEL_CLOCKS_GPOUT_1 # Function clk_gpout1
                jal gpio_set_ctrl_funcsel
                jal gpio_clr_pad_iso # Clear isolation pad of GPIO15
                m_pop_ra_a0___a3
                ret                  # Return
