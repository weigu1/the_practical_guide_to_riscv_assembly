### srs_pio.S
### weigu.lu
### Here we collect subroutines to use pio blocks and state machines

### In this library we use one state machine per PIO block. As the 4 state machines in a
### PIO block share the same instruction memory we would need a another subroutine to
### combine the programs of the used state machines in a block.


### - init_pio_smx          - Initialize state machine number x (0-11)
### - pio_smx_enable        - Enable the state machine
### - pio_smx_disable       - Disable the state machine
### - pio_smx_set_clkdiv    - Set new values for the ckock integer and fractional divider
### - pio_smx_set_freq      - Set a new state machine frequency
###
### HELPER
### - pio_smx_calc_piox_smn - Calculate the piox and smn numbers
### - pio_smx_calc_offsets  - Calculate the piox and smn address offsets
### - pio_load_prog         - Load a pio program to the instr. memory register (32 reg.)
### - pio_smx_calc_freq     - Calculate the int. and frac. part, return word for CLKDIV
### - pio_smx_init_n_gpios  - Initialize n GPIO to use with PIO state machine.

#include "rp2350_definitions.S"

        .section .text              # Code section
        .balign 4

/* Subroutine init_pio_smx
   Parameter a0 = Number of the state machine SMx (0-11)
   Parameter a1 = Address of the state machine program to load
   Initialize state machine number x (0-11).
   From the state machine number (SMx, 0-11) we calculate the PIO block number
   (PIOx in t0) and the state machine number in the PIO block (SMn in t1).
   Then we deassert the PIOx block reset, copy the PIO program to the instruction memory
   and initialize the 5 state machine register. */
        .global init_pio_smx        # Make visible to linker (if needed)
init_pio_smx:   m_push_ra_a0___t1
                mv t0, a0           # Save smx to t0
                mv a4, a1           # Save address of the sm program to load (a1) to a4
                # Deassssert the PIOx reset
                jal pio_smx_calc_piox_smn # Get PIOx number (return value a1)
                li a2, B_RESET_PIO0 # Reset number of PIO0
                add a2, a2, a1      # Add PIOx number to create reset mask
                li a3, 1
                sll a0, a3, a2      # Create mask Reset PIOx by shifting 1 to right pos.
                jal set_clr_resets  # Call subroutine to set+clr the resets, mask in a0
                # Calculate offsets
                mv a0,t0            # Restore smx
                jal pio_smx_calc_offsets # Calculate offsets PIOx in a1, SMn in a2
                mv t0, a1           # PIOx (0-2) address offset
                mv t1, a2           # SMn (0-3) address offset
                # Load the PIO program to the instruction memory
                addi a0, a4, 38     # Address of the real PIO program (offset +38)
                mv a1, t0           # PIOx (0-2) address offset
                lhu a2, 36(a4)      # Number of instructions to load = loop counter
                jal piox_load_prog  # Load sm program to the instruction memory reg.
                mv a0, a4           # Save address of the sm program to load to a0
                # SMx_CLKDIV register
                lbu a1, 0(a0)       # FRAC (8bit)
                slli a1, a1, 8      # Shift to position
                lhu a2, 2(a0)       # INT (16bit)
                slli a2, a2, 16     # Shift to position
                add a1, a1, a2      # Sum up; create SMx_CLKDIV word
                li a5, PIO0_SM0_CLKDIV_C # Load CLKDIV_C base (atomic clear)
                add a5, a5, t0      # Add the PIOx offset
                add a5, a5, t1      # Add the SMn offset
                li a2, 0xFFFFFF00
                sw a2, 0(a5)        # Atomic clear bits that are not reserved
                li a5, PIO0_SM0_CLKDIV_S # Load CLKDIV_S base (atomic set)
                add a5, a5, t0      # Add the PIOx offset
                add a5, a5, t1      # Add the SMn offset
                sw a1, 0(a5)        # Save CLKDIV word to the PIOx SMn register address
                # SMx_EXECCTRL register
                lbu a1, 4(a0)       # STATUS_N (5bit)
                lbu a2, 5(a0)       # STATUS_SEL (2bit)
                slli a2, a2, 5      # Shift to position
                lbu a3, 6(a0)       # WRAP_BOTTOM (5bit)
                slli a3, a3, 7      # Shift to position
                lbu a4, 7(a0)       # WRAP_TOP (5bit)
                slli a4, a4, 12     # Shift to position
                lbu a5, 8(a0)       # OUT_STICKY (1bit)
                slli a5, a5, 17     # Shift to position
                lbu a6, 9(a0)       # INLINE_OUT_EN (1bit)
                slli a6, a6, 18     # Shift to position
                lbu a7, 10(a0)      # OUT_EN_SEL (5bit)
                slli a7, a7, 19     # Shift to position
                add a1, a1, a2      # Sum up
                add a1, a1, a3
                add a1, a1, a4
                add a1, a1, a5
                add a1, a1, a6
                add a1, a1, a7
                lbu a2, 11(a0)      # JMP_PIN (5bit)
                slli a2, a2, 24     # Shift to position
                lbu a3, 12(a0)      # SIDE_PINDIR (1bit)
                slli a3, a3, 29     # Shift to position
                lbu a4, 13(a0)      # SIDE_EN (1bit)
                slli a4, a4, 30     # Shift to position
                add a1, a1, a2      # Sum up; create SMx_EXECCTRL word
                add a1, a1, a3
                add a1, a1, a4
                li a5, PIO0_SM0_EXECCTRL # Load EXECCTRL base
                add a5, a5, t0      # Add the PIOx offset
                add a5, a5, t1      # Add the SMn offset
                sw a1, 0(a5)        # Save EXECCTRL word to the PIOx SMn register address
                # SMx_SHIFTCTRL register
                lbu a1, 14(a0)      # IN_COUNT (5bit)
                lbu a2, 15(a0)      # FJOIN_RX_GET (1bit)
                slli a2, a2, 14     # Shift to position
                lbu a3, 16(a0)      # FJOIN_RX_PUT (1bit)
                slli a3, a3, 15     # Shift to position
                lbu a4, 17(a0)      # AUTOPUSH (1bit)
                slli a4, a4, 16     # Shift to position
                lbu a5, 18(a0)      # AUTOPULL (1bit)
                slli a5, a5, 17     # Shift to position
                lbu a6, 19(a0)      # IN_SHIFTDIR (1bit)
                slli a6, a6, 18     # Shift to position
                lbu a7, 20(a0)      # OUT_SHIFTDIR (1bit)
                slli a7, a7, 19     # Shift to position
                add a1, a1, a2      # Sum up
                add a1, a1, a3
                add a1, a1, a4
                add a1, a1, a5
                add a1, a1, a6
                add a1, a1, a7
                lbu a2, 21(a0)      # PUSH_THRESH (5bit)
                slli a2, a2, 20     # Shift to position
                lbu a3, 22(a0)      # PULL_THRESH (5bit)
                slli a3, a3, 25     # Shift to position
                lbu a4, 23(a0)      # FJOIN_TX (1bit)
                slli a4, a4, 30     # Shift to position
                lbu a5, 24(a0)      # FJOIN_RX (1bit)
                slli a5, a5, 31     # Shift to position
                add a1, a1, a2      # Sum up create SMx_SHIFTCTRL word
                add a1, a1, a3
                add a1, a1, a4
                add a1, a1, a5
                li a5, PIO0_SM0_SHIFTCTRL_C # Load SHIFTCTRL_C base (atomic clear)
                add a5, a5, t0      # Add the PIOx offset
                add a5, a5, t1      # Add the SMn offset
                li a2, 0xFFFFC01F
                sw a2, 0(a5)        # Atomic clear bits that are not reserved
                li a5, PIO0_SM0_SHIFTCTRL_S # Load SHIFTCTRL_S base (atomic set)
                add a5, a5, t0      # Add the PIOx offset
                add a5, a5, t1      # Add the SMn offset
                sw a1, 0(a5)        # Save SHIFTCTRL word to the PIOx SMn register addr.
                # SMx_INSTR register
                lhu a1, 26(a0)      # OUT_BASE (5bit)
                li a5, PIO0_SM0_INSTR_C # Load INSTR_C base (atomic clear)
                add a5, a5, t0      # Add the PIOx offset
                add a5, a5, t1      # Add the SMn offset
                li a2, 0x0000FFFF
                sw a2, 0(a5)        # Atomic clear bits that are not reserved
                li a5, PIO0_SM0_INSTR_S # Load INSTR base (atomic set)
                add a5, a5, t0      # Add the PIOx offset
                add a5, a5, t1      # Add the SMn offset
                sw a1, 0(a5)        # Save pinctrl word to the PIOx SMn register address
                # SMx_PINCTRL register
                lbu a1, 28(a0)      # OUT_BASE (5bit)
                lbu a2, 29(a0)      # SET_BASE (5bit)
                slli a2, a2, 5      # Shift to position
                lbu a3, 30(a0)      # SIDESET_BASE (5bit)
                slli a3, a3, 10     # Shift to position
                lbu a4, 31(a0)      # IN_BASE (5bit)
                slli a4, a4, 15     # Shift to position
                lbu a5, 32(a0)      # OUT_COUNT (6bit, 0-32)
                slli a5, a5, 20     # Shift to position
                lbu a6, 33(a0)      # SET_COUNT (3bit, 0-5)
                slli a6, a6, 26     # Shift to position
                lbu a7, 34(a0)      # SIDESET_COUNT (3bit, 0-5)
                slli a7, a7, 29     # Shift to position
                add a1, a1, a2      # Sum up; create pinctrl word
                add a1, a1, a3
                add a1, a1, a4
                add a1, a1, a5
                add a1, a1, a6
                add a1, a1, a7
                li a5, PIO0_SM0_PINCTRL # Load PINCTRL base
                add a5, a5, t0      # Add the PIOx offset
                add a5, a5, t1      # Add the SMn offset
                sw a1, 0(a5)        # Save pinctrl word to the PIOx SMn register address
                m_pop_ra_a0___t1
                ret

/* Subroutine pio_smx_enable
   Parameter a0 = Number of the state machine SMx (0-11)
   Enable the state machine.
   After calculating the PPIOx number and the number of the sate machine in the PIO block
   SMn, we can calculate the PIOx base address. We use atomic set to first restart the
   state machine and the clock divider and finally we enable the state machine itself. */
        .global pio_smx_enable      # Make visible to linker (if needed)
pio_smx_enable: m_push_ra_a0___a4
                jal pio_smx_calc_piox_smn # Calculate PIOx and SMn
                mv a3, a2           # Save SMn to a3
                jal pio_smx_calc_offsets # Calculate offsets PIOx in a1, SMn in a2
                li a4, PIO0_CTRL_S  # Get base address
                add a4, a4, a1      # Add PIOx_BASE offset
                li a0, 1
                sll a1, a0, a3      # Create bitmask SMn in a1
                slli a2, a1, 4      # Shift bitmask SMn to bit 4 SM_RESTART
                sw a2, 0(a4)        # Restart SMn
                slli a2, a1, 8      # Shift bitmask SMn to bit 8 CLKDIV_RESTART
                sw a2, 0(a4)        # Restart SMn clock divider
                sw a1, 0(a4)        # Enable SMn (no shift, bit 0 SM_ENABLE)
                m_pop_ra_a0___a4
                ret

/* Subroutine pio_smx_disable
   Parameter a0 = Number of the state machine SMx (0-11)
   Disable the state machine.
   After calculating the PPIOx number and the number of the sate machine in the PIO block
   SMn, we can calculate the PIOx base address. We use atomic clear to disable the sm. */
        .global pio_smx_disable     # Make visible to linker (if needed)
pio_smx_disable: m_push_ra_a0___a4
                jal pio_smx_calc_piox_smn # Calculate PIOx and SMn
                mv a3, a2           # Save SMn to a3
                jal pio_smx_calc_offsets # Calculate offsets PIOx in a1, SMn in a2
                li a4, PIO0_CTRL_C  # Get base address
                add a4, a4, a1      # Add PIOx_BASE offset
                li a0, 1
                sll a1, a0, a3      # Create bitmask SMn in a1
                sw a1, 0(a4)        # Disable SMx (no shift, bit 0 SM_ENABLE)
                m_pop_ra_a0___a4
                ret

/* Subroutine pio_smx_set_clkdiv
   Parameter a0 = Number of the state machine SMx (0-11)
   Parameter a1 = CLKDIV register value (0xIIIIFF00)
   Set new values for the clock integer and fractional divider.
   We calculate PIOx and SMn be able to address the right `CLKDIV` and `PIOx_CTRL` reg..
   We clear `CLKDIV` and then set the new `CLKDIV` value. We need to restart `CLKDIV`. */
        .global pio_smx_set_clkdiv  # Make visible to linker (if needed)
pio_smx_set_clkdiv: m_push_ra_a0___a4
                mv a4, a1           # Save CLKDIV
                jal pio_smx_calc_offsets # Calculate offsets PIOx in a1, SMn in a2
                li a3, PIO0_SM0_CLKDIV_C # Load CLKDIV_C base (atomic clear)
                add a3, a3, a1      # Add the PIOx offset
                add a3, a3, a2      # Add the SMn offset
                li a0, 0xFFFFFF00
                sw a0, 0(a3)        # Atomic clear bits that are not reserved
                li a3, PIO0_SM0_CLKDIV_S # Load CLKDIV_S base (atomic set)
                add a3, a3, a1      # Add the PIOx offset
                add a3, a3, a2      # Add the SMn offset
                sw a4, 0(a3)        # Save CLKDIV word to the PIOx SMn register address
                li a4, PIO0_CTRL_C  # Get base address
                add a4, a4, a1      # Add PIOx_BASE offset
                li a3, PIO0_CTRL_S  # Get base address
                add a3, a3, a1      # Add PIOx_BASE offset
                li a0, 0x00000F00   # Clear 4 bit CLKDIV_RESTART
                sw a0, 0(a4)
                li a0, 1
                sll a4, a0, a2      # Create bitmask SMx in a4
                slli a0, a4, 8      # Shift bitmask SMx to bit 8 CLKDIV_RESTART
                sw a0, 0(a3)        # Restart SMx clock divider
                m_pop_ra_a0___a4
                ret

/* Subroutine pio_smx_set_freq
   Parameter a0 = Number of the state machine SMx (0-11)
   Parameter a1 = State machine frequency in Hz (= sysclk/(int + frac/256, lowest = 0)
   Parameter a2 = Use fractional part (if 0 omit frac part, no jitter)
   Parameter a3 = System clock frequency (normally 150MHz for Pico2)
   Set a new state machine frequency.
   The minimal frequency with 150MHz is 2288,8184Hz (/65536)! */
   .global pio_smx_set_freq        # Make visible to linker (if needed)
pio_smx_set_freq: m_push_ra_a0___a4
                mv a4, a0           # Save number of the state machine
                mv a0, a3           # First parameter must be system clock
                jal pio_smx_calc_freq # Calculate the int. and frac. part, return CLKDIV
                mv a1, a0           # CLKDIV to second parameter
                mv a0, a4           # Restore number of the state machine to first para.
                jal pio_smx_set_clkdiv  # Set new values for CLKDIV
                m_pop_ra_a0___a4
                ret

/*------ Helper functions-----------------------------------------------------------*/

/* Subroutine pio_smx_calc_piox_smn
   Parameter a0 = Number of the state machine SMx (0-11)
   Return value a0 = Number of the state machine SMx (0-11)
   Return value a1 = PIOx (0-2) number
   Return value a2 = SMn (0-3) number
   Calculate the piox and smn numbers. */
        .global pio_smx_calc_piox_smn # Make visible to linker (if needed)
pio_smx_calc_piox_smn: m_push_ra_a3
                li a3, 4
                rem a2, a0, a3      # Get state machine number in PIOx SMn (0-3)
                div a1, a0, a3      # Get PIOx (0-2) number
                m_pop_ra_a3
                ret

/* Subroutine pio_smx_calc_offsets
   Parameter a0 = Number of the state machine SMx (0-11)
   Return value a0 = Number of the state machine SMx (0-11)
   Return value a1 = PIOx (0-2) address offset (0x00000000, 0x00100000, 0x00200000)
   Return value a2 = SMn (0-3) address offset (0x00, 0x18, 0x30, 0x48)
   Calculate the piox and smn address offsets. */
        .global pio_smx_calc_offsets      # Make visible to linker (if needed)
pio_smx_calc_offsets: m_push_ra_a3
                jal pio_smx_calc_piox_smn
                slli a1, a1, 20     # Get PIOx_BASE offset from PIO number
                li a3, 24           # 6 register *4 byte per SM (0x18)
                mul a2 ,a2, a3      # Get offset for SMn in PIO block
                m_pop_ra_a3
                ret

/* Subroutine piox_load_prog
   Parameter a0 = Address of the pio sm program to load
   Parameter a1 = PIOx (0-2) address offset (0x00000000, 0x00100000 or 0x00200000)
   Parameter a2 = Number of instructions to load
   Load a pio program to the instruction memory register (32 reg.).
   After calculating the PIOx base address we use atomic clear in a first loop to clear
   all 32 register. In the second loop we copy the program to the register by using the
   second parameter a2 (number of instructions) as loop counter. */
        .global piox_load_prog      # Make visible to linker (if needed)
piox_load_prog: m_push_ra_a0___a5
                li a4, PIO0_INSTR_MEM0_C # Address of instr_mem register (base, aclr)
                add a4, a4, a1      # INSTR_MEM0 clear base address (register pointer)
                li a5, 32           # Counter to clear all instr. memory register
                li a3, 0x0000FFFF
piox_lp_loop1:  sw a3, 0(a4)        # Loop to atomic clear all 32 instr. memory register
                addi a4, a4, 4      # Increment INSTR_MEM address
                addi a5, a5, -1     # Decrement counter
                bnez a5, piox_lp_loop1
                li a4, PIO0_INSTR_MEM0_S # Address of instr_mem register (base, aset)
                add a4, a4, a1      # INSTR_MEM0 base address in a4 (register pointer)
piox_lp_loop2:  lhu a3, 0(a0)       # Load instruction (16 bit, half word)
                sw a3, 0(a4)        # Store to instruction memory register
                addi a0, a0, 2      # Increment program address pointer (half words)
                addi a4, a4, 4      # Increment instr_mem register pointer
                addi a2, a2, -1     # Decrement loop counter
                bnez a2, piox_lp_loop2 #
                m_pop_ra_a0___a5
                ret

/* Subroutine pio_smx_calc_freq
   Parameter a0 = System clock frequency (normally 150MHz for Pico2)
   Parameter a1 = State machine frequency in Hz (= sysclk/(int + frac/256)
   Parameter a2 = Use fractional part (if 0 omit frac part, no jitter)
   Return value a0 = CLKDIV word
   Calculate the int. and frac. part and return word for CLKDIV.
   The minimal frequency can use is system_clock/65536. So first we check if the given
   frequency is below and set `CLKDIV to zero (min freq) if this is the case. Then we
   calculate int = system clock/frequency and shift the bits in place. With no jitter we
   can return the value. If not we calculate the fractional part, avoiding clipping,
   shift it in place and return the value for `CLKDIV`. */
        .global pio_smx_calc_freq   # Make visible to linker (if needed)
pio_smx_calc_freq: m_push_ra_a1___a4
                beqz a1, calc_smxf_min # Avoid division through zero!
                srli a3, a0, 16     # Check if minimal frequency f_sm = sys_clk/65536
                ble a1, a3, calc_smxf_min
                divu a3, a0, a1     # INT = sys_clk/frequency_sm
                slli a3 , a3, 16    # Move to position (upper 16 bit (31:16))
                beqz a2, calc_smxf_nf # Check if fractional calculation is requested
                remu a4, a0, a1     # Frequency reminder part rem = sys_clk%frequency_sm
                slli a4, a4, 8      # Multiply rem * 256;
                srli a0, a1, 1      # Frequency f_sm/2
                add a4, a4, a0      # (rem*256)+(f_sm/2)
                divu a4, a4, a1     # FRAC  = ((rem*256)+(f_sm/2))/f_sm
                li a0, 256          # OVERFLOW PROTECTION
                blt a4, a0, calc_smxf_sc # Skip clip
                li a4, 255          # Clip to max 8-bit value if it rounds up to 256
calc_smxf_sc:   slli a4 , a4, 8     # Move to position (upper 16 bit (31:16))
                add a3, a3, a4
calc_smxf_nf:   mv a0, a3           # Return clkdiv word in a0
                j calc_smxf_ret
calc_smxf_min:  mv a0, zero         # We get minimal frequency with clkdiv = 0 (/65536)
calc_smxf_ret:  m_pop_ra_a1___a4
                ret


/* Subroutine pio_smx_init_n_gpios
   Parameter a0 = GPIOx number (lowest)
   Parameter a1 = Number of the state machine (0-11)
   Parameter a2 = Number of pins to initialize as output for PIO (Counter)
   Initialize n GPIO to use with PIOx state machine.
   It is important to use here OEOVER_ENABLE to enable the output. This overrides
   standard OE logic. First we deassert the GPIO reset. Then in a loop we set the
   function to PIOx, enable OEOVER, clear the isolation pad., set the drive to 12mA and
   set the GPIO to LOW. */
        .global pio_smx_init_n_gpios # Make visible to linker (if needed)
pio_smx_init_n_gpios: m_push_ra_a0___a4
                jal handle_resets_gpio # Reset essential subsystem components
                mv a3, a0           # Save GPIOx number
                mv a4, a2           # Save Counter
                mv a0, a1
                jal pio_smx_calc_piox_smn # Calculate PIOx in a1, SMn in a2
                mv a0, a3           # Restore GPIOx number
                mv a2, a4           # Restore counter
                li a3, M_GPIO_CTRL_FUNCSEL_PIO0 # Select funct. 6 PIO0 for GPIOx
                add a3, a3, a1      # Function numbers: PIO0 = 6, PIO1 = 7, PIO2 = 8
pio_smx_ing_loop: mv a1, a3
                jal gpio_set_ctrl_funcsel # Init the multiplexer (in GPIOx_CTRL)
                li a1, M_GPIO_CTRL_OEOVER_ENABLE # Enable output
                jal gpio_set_oeover # This overrides standard OE logic
                jal gpio_clr_pad_iso # Clear pad isolation bit (GPIOx nr in a0)
                li a1, M_DRIVE_12mA # Set Pad to 12mA
                jal gpio_set_drive
                li a1, 0
                jal gpio_set_slewrate
                li a1, 0
                jal gpio_set_schmitt
                jal gpio_set_low    # Set GPIO to LOW
                addi a0, a0, 1
                addi a2, a2, -1
                bnez a2, pio_smx_ing_loop
                m_pop_ra_a0___a4
                ret
