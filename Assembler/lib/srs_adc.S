### srs_adc.S
### weigu.lu
### Here we collect all subroutines to use the ADC
###
### - init_adc             - Initialize the ADC
### - adc_select_input     - Calculate channel number and set AINSEL bits
### - adc_read_once        - Read ADC when ready, return raw value in a0
### - adc_start_free       - Start the free running mode (use in setup)
### - adc_read_free        - Read ADC RESULT register (raw value in a0)
### - adc_temp_on          - Power on temperature sensor
### - adc_temp_off         - Power off temperature sensor
### - adc_val_change       - Check if ADC value has changed beyond the sensitivity limit
### - adc_val_change_128   - Check if ADC value has changed (sens +-32, pot. val. 0-127)
### - adc_val_change_64    - Check if ADC value has changed (sens +-64, pot. val. 0-63)
### - adc_val_change_8     - Check if ADC value has changed (sens +-512, pot. val. 0-7)
###
### HELPER
### - adc_voltage_mV       - Calculate the ADC value in mV from the raw value
### - adc_calc_temp        - Calculate the temperature in degree
###
### MEMORY (words/bytes)
### - adc_old_values (3/12)

#include "rp2350_definitions.S"

        .section .text              # Code section
        .balign 4

/* Subroutine init_adc
   No parameter
   Initialize the ADC.
   Init ADC clock to 48MHz (PLL USB). Deassert ADC reset. Power ADC and enable the
   ADC clock (set EN bit). Wait until READY bit is set. */
        .global init_adc            # Make visible to linker (if needed)
init_adc:       m_push_ra_a1_a2
                #jal init_adc_clk   # Init ADC clock to 48MHz (PLL USB)
                jal handle_reset_adc # Deassert ADC reset
                li a1, ADC_CS_S     # Control and status reg. atomic set
                li a2, 1 << B_ADC_CS_EN # Power ADC and enable ADC clock
                sw a2, 0(a1)
                li a1, ADC_CS
init_adc_loop:  lw a2, 0(a1)        # Wait until READY bit is set to start conversion
                andi a2, a2, 1 << B_ADC_CS_READY
                beqz a2, init_adc_loop
                m_pop_ra_a1_a2
                ret

/* Subroutine adc_select_input
   Parameter a0 = GPIOx number
   Calculate channel number and set AINSEL bits
   Read ADC_CS and clear the 4 AINSEL bits (12:15). Calculate channel number from the
   GPIOx in a0. Shift the channel number and set the high bits with OR. */
        .global adc_select_input    # Make visible to linker (if needed).
adc_select_input: m_push_ra_a1___a3
                li a1, ADC_CS       # Get content of ADC_CS
                lw a2, 0(a1)
                li a3, ~0xF000
                and a2, a2, a3      # Clear 4 AINSEL bits (12:15)
                add a3, a0, -ADC_BASE_GPIO # Calculate channel from GPIO pin
                slli a3, a3, B_ADC_CS_AINSEL_0 # Shift channel to lowest AINSEL bit
                or a2, a2, a3       # Set high bits
                sw a2, 0(a1)        # Save back
                m_pop_ra_a1___a3
                ret

/* Subroutine adc_read_once
   No parameter
   Return value a0 = ADC value (0-4095)
   Read ADC when ready, return raw value in a0
   Start a conversion and wait until READY. Return masked RESULT value */
        .global adc_read_once       # Make visible to linker (if needed).
adc_read_once:  m_push_ra_a1_a2
                li a1, ADC_CS_S     # Start conversion
                li a2, 1 << B_ADC_CS_START_ONCE
                sw a2, 0(a1)
                li a1, ADC_CS
adc_read_1_loop: lw a2, 0(a1)       # Conversion loop
                andi a2, a2, 1 << B_ADC_CS_READY
                beqz a2, adc_read_1_loop # Stay in loop until READY bit set
                li a1, ADC_RESULT   # Get content of RESULT register
                lw a0, 0(a1)
                li a1, M_ADC_RESULT
                and a0, a0, a1      # Mask 12 bit with result (set reserved bits to 0)
                m_pop_ra_a1_a2
                ret

/* Subroutine adc_start_free
   No parameter
   Start the free running mode at full speed
   Set the START_MANY bit in ADC_CS. */
        .global adc_start_free      # Make visible to linker (if needed).
adc_start_free: m_push_ra_a1_a2
                li a1, ADC_CS_S     # Start free running mode
                li a2, 1 << B_ADC_CS_START_MANY
                sw a2, 0(a1)
                m_pop_ra_a1_a2
                ret

/* Subroutine adc_read_free
   No parameter
   Return value a0 = ADC value (0-4095)
   Read ADC RESULT register (raw value in a0). */
        .global adc_read_free       # Make visible to linker (if needed).
adc_read_free:  m_push_ra_a1
                li a1, ADC_RESULT   # Get content of RESULT register
                lw a0, 0(a1)
                li a1, M_ADC_RESULT
                and a0, a0, a1      # Mask 12 bit with result (set reserved bits to 0)
                m_pop_ra_a1
                ret

/* Subroutine adc_temp_on
   No parameter
   Power on temperature sensor. */
        .global adc_temp_on         # Make visible to linker (if needed).
adc_temp_on:    m_push_ra_a1_a2
                li a1, ADC_CS_S
                li a2, 1 << B_ADC_CS_TS_EN
                sw a2, 0(a1)
                m_pop_ra_a1_a2
                ret

/* Subroutine adc_temp_off
   No parameter
   Power off temperature sensor. */
        .global adc_temp_off        # Make visible to linker (if needed).
adc_temp_off:   m_push_ra_a1_a2
                li a1, ADC_CS_C
                li a2, 0 << B_ADC_CS_TS_EN
                sw a2, 0(a1)
                m_pop_ra_a1_a2
                ret

/* Subroutine adc_val_change
   Parameter a0 = New ADC value (0-4095)
   Parameter a1 = ADCx number (0-2)
   Parameter a2 = Absolute sensitivity limit (e,g +/-10)
   Return value a0: ADCx value (0-4095)
   Return value a1: 1 if the value changed beyond the  sensivity limit, 0 for no change
   Check if new ADC value has changed beyond the sensitivity limit.
   We load the old value from a table. Then we calculate the difference between new and
   old value and use a branchless "absolute value" trick. With shift right arithmetic immediate (`srai`) by 31. This gives us a variable containing -1 if negative and 0 if
   positive. A combination of xor and sub does nothing if the difference was positive
   but calculates the two's complement if the difference was negative. So we get the
   absolute value of the difference. With set if less we compare the sensitivity limit
   with the abs. diff. and set the return value a1 to `1` if the abs. value is bigger
   than the limit. If there was a change, we save the new value to the old value. */
        .global adc_val_change      # Make visible to linker (if needed)
adc_val_change: m_push_ra_a2___a5
                la a5, adc_old_values # Old value base address
                slli a1, a1, 2      # Calculate ADCx offset (*4, word = 4 byte)
                add a5, a5, a1      # Add ADCx offset
                lw a1, 0(a5)        # Get old ADCx value
                sub  a3, a0, a1     # new_val - old_val (can be negative)
                srai a4, a3, 31     # a4 = 0xFFFFFFFF (-1) if neg., 0x00000000 if pos.
                xor  a3, a3, a4     # if a4==-1 invert val. and add +1 -> 2's complement
                sub  a3, a3, a4     # If a4 = 0 no change so a3 = abs(new_val - old_val)
                slt  a1, a2, a3     # If boundary < abs_diff, a0 = 1 else a0 = 0
                beqz a1, adc_valch_ret
                sw a0, 0(a5)        # If change: old ADC value = new value
adc_valch_ret:  m_pop_ra_a2___a5
                ret

/* Subroutine adc_val_change_128
   Parameter a0 = New ADC value (0-4095)
   Parameter a1 = ADCx number (0-2)
   Return value a0: ADCx value (0-4095)
   Return value a1: 1 if the value changed beyond the sensivity limit, 0 for no change
   Return value a2: Trimmed ADC value (0-127)
   Check if new ADC value has changed beyond a sensitivity of +-32. Pot value = 0-127
   Same as adc_val_change, but sensitivity is fix (+-32) abd we trim the pot value to
   0-127 (we don't divide by zero) and pass this value in a third parameter (a2). */
        .global adc_val_change_128  # Make visible to linker (if needed)
adc_val_change_128: m_push_ra_a3___a5
                slli a1, a1, 2      # Calculate ADCx offset (*4, word = 4 byte)
                la a5, adc_old_values # Old value base address
                add a5, a5, a1      # Add ADCx offset
                lw a1, 0(a5)        # Get old ADCx value
                sub  a3, a0, a1     # new_val - old_val (can be negative)
                srai a4, a3, 31     # a4 = 0xFFFFFFFF (-1) if neg., 0x00000000 if pos.
                xor  a3, a3, a4     # if a4==-1 invert val. and add +1 -> 2's complement
                sub  a3, a3, a4     # If a4 = 0 no change so a3 = abs(new_val - old_val)
                li a2, 32           # sensitivity is +- 32/4096 which gives 128 step
                slt  a1, a2, a3     # If boundary < abs_diff, a0 = 1 else a0 = 0
                beqz a1, adc_vc128_ndz
                sw a0, 0(a5)        # If change: old ADC value = new value
adc_vc128_ndz:  blt a0, a2, adc_vc128_retz # Do not divide by zero
                srli a2, a0, 5      # Reduce to 0-127 (4096:32)
                j adc_vc128_ret
adc_vc128_retz: mv a2, zero
adc_vc128_ret:  m_pop_ra_a3___a5
                ret

/* Subroutine adc_val_change_64
   Parameter a0 = New ADC value (0-4095)
   Parameter a1 = ADCx number (0-2)
   Return value a0: ADCx value (0-4095)
   Return value a1: 1 if the value changed beyond the sensivity limit, 0 for no change
   Return value a2: Trimmed ADC value (0-7)
   Check if new ADC value has changed beyond a sensitivity of +-64. Pot value = 0-63
   Same as adc_val_change, but sensitivity is fix (+-64) abd we trim the pot value to
   0-63 (we don't divide by zero) and pass this value in a third parameter (a2). */
        .global adc_val_change_64  # Make visible to linker (if needed)
adc_val_change_64: m_push_ra_a3___a5
                slli a1, a1, 2      # Calculate ADCx offset (*4, word = 4 byte)
                la a5, adc_old_values # Old value base address
                add a5, a5, a1      # Add ADCx offset
                lw a1, 0(a5)        # Get old ADCx value
                sub  a3, a0, a1     # new_val - old_val (can be negative)
                srai a4, a3, 31     # a4 = 0xFFFFFFFF (-1) if neg., 0x00000000 if pos.
                xor  a3, a3, a4     # if a4==-1 invert val. and add +1 -> 2's complement
                sub  a3, a3, a4     # If a4 = 0 no change so a3 = abs(new_val - old_val)
                li a2, 64           # sensitivity is +- 64/4096 which gives 64 step
                slt  a1, a2, a3     # If boundary < abs_diff, a0 = 1 else a0 = 0
                beqz a1, adc_vc64_ndz
                sw a0, 0(a5)        # If change: old ADC value = new value
adc_vc64_ndz:   blt a0, a2, adc_vc64_retz # Do not divide by zero
                srli a2, a0, 9      # Reduce to 0-64 (4096:64)
                j adc_vc64_ret
adc_vc64_retz:  mv a2, zero
adc_vc64_ret:   m_pop_ra_a3___a5
                ret

/* Subroutine adc_val_change_8
   Parameter a0 = New ADC value (0-4095)
   Parameter a1 = ADCx number (0-2)
   Return value a0: ADCx value (0-4095)
   Return value a1: 1 if the value changed beyond the sensivity limit, 0 for no change
   Return value a2: Trimmed ADC value (0-7)
   Check if new ADC value has changed beyond a sensitivity of +-32. Pot value = 0-127
   Same as adc_val_change, but sensitivity is fix (+-32) abd we trim the pot value to
   0-127 (we don't divide by zero) and pass this value in a third parameter (a2). */
        .global adc_val_change_8  # Make visible to linker (if needed)
adc_val_change_8: m_push_ra_a3___a5
                slli a1, a1, 2      # Calculate ADCx offset (*4, word = 4 byte)
                la a5, adc_old_values # Old value base address
                add a5, a5, a1      # Add ADCx offset
                lw a1, 0(a5)        # Get old ADCx value
                sub  a3, a0, a1     # new_val - old_val (can be negative)
                srai a4, a3, 31     # a4 = 0xFFFFFFFF (-1) if neg., 0x00000000 if pos.
                xor  a3, a3, a4     # if a4==-1 invert val. and add +1 -> 2's complement
                sub  a3, a3, a4     # If a4 = 0 no change so a3 = abs(new_val - old_val)
                li a2, 512          # sensitivity is +- 512/4096 which gives 8 step
                slt  a1, a2, a3     # If boundary < abs_diff, a0 = 1 else a0 = 0
                beqz a1, adc_vc8_ndz
                sw a0, 0(a5)        # If change: old ADC value = new value
adc_vc8_ndz:    blt a0, a2, adc_vc8_retz # Do not divide by zero
                srli a2, a0, 9      # Reduce to 0-8 (4096:512)
                j adc_vc8_ret
adc_vc8_retz:   mv a2, zero
adc_vc8_ret:    m_pop_ra_a3___a5
                ret

/* Subroutine adc_voltage_mV
   Parameter a0 = Raw ADC value (0-4095)
   Return value a0 = Voltage in mV
   Calculate the ADC value in mV from the raw value ADC_mV = ADC_raw*3300/4095. */
        .global adc_voltage_mV      # Make visible to linker (if needed).
adc_voltage_mV: m_push_ra_a1
                li a1, 3300
                mul a0, a0, a1
                li a1, 4095
                div a0, a0, a1
                m_pop_ra_a1
                ret

/* Subroutine adc_calc_temp
   Parameter a0 = raw value
   Return value a0 = Integer part of the temperature in degree
   Return value a1 = Fractional part of the temperature in degree
   Calculate the temperature in degree.
   T = (27000 - (ADC_mV*10000000-706000000)/1721)/1000. */
        .global adc_calc_temp       # Make visible to linker (if needed).
adc_calc_temp:  m_push_ra_a2
                jal adc_voltage_mV  # Calculate ADC_mV from raw value
                li a2, 1000000
                mul a0, a0, a2      # ADC_mV*10000000
                li a2, 706000000
                sub a0, a0, a2      # ADC_mV*10000000-706000000
                li a2, 1721
                div a0, a0, a2      # ADC_mV*10000000-706000000)/1721
                li a2, 27000
                sub a0, a2, a0      # T_mC = 27000 - (ADC_mV*10000000-706000000)/1721
                mv a1, a0
                li a2, 1000
                divu a0, a0, a2     # Get integer part (a0) T_int = T_mC/1000
                remu a1, a1, a2     # Get fractional part (a1) T_fract = T_mC%1000
                m_pop_ra_a2
                ret

        .section .bss.adc, "aw", @nobits # "@nobits" tells ass. this takes 0 disk space
        .balign 4
         # 3x space for old ADC0-ADC2 values needed to check if a change occurred
adc_old_values:
        .space 3*4

        .section .txt              # Switch back to text, always do this to avoid errors!
        .balign 4



