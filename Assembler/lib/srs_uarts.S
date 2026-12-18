### srs_uart.S
### weigu.lu
### Here we collect subroutines to use UART0 and UART1
###
### If you use the minimal linker script uncomment the following subroutine:
### uart1_println_memory_map!
###
### UART0
### - init_uart0               - Initialize UART0 with 8N1
### - uart0_clr_rx_fifo        - Clear RX FIFO from UART0
### - uart0_read_byte          - Read a byte from UART0
### - uart0_write_byte         - Write a byte to UART0
### - uart0_println            - Print a newline
### - uart0_printsp            - Print a space
### - uart0_printus            - Print an underscore character
### - uart0_print_string       - Print a NULL-Byte terminated string to UART0
### - uart0_println_string     - Print a NULL-Byte terminated string + newline to UART0
### - uart0_print_byte_hex     - Print a byte in hex to UART0
### - uart0_println_byte_hex   - Print a byte in hex + newline to UART0
### - uart0_print_2byte_hex    - Print 2 byte (integer) in hex to UART0
### - uart0_println_2byte_hex  - Print 2 byte (integer) in hex + newline to UART0
### - uart0_print_4byte_hex    - Print 4 byte (word) in hex to UART0
### - uart0_println_4byte_hex  - Print 4 byte (word) in hex + newline to UART0
### - uart0_print_byte         - Print a byte to UART0
### - uart0_println_byte       - Print a byte + newline to UART0
### - uart0_print_2byte        - Print 2 byte (integer) to UART0
### - uart0_println_2byte      - Print 2 byte (integer) + newline to UART0
### - uart0_print_4byte        - Print 4 byte (word) to UART0
### - uart0_println_4byte      - Print 4 byte (word) + newline to UART0
### - uart0_println_mem_hex    - Displays bytes in memory in hexadecimal
### - uart0_println_mem_4b_hex - Displays half-words in memory in hexadecimal
### - uart0_println_mem_2b_hex - Displays words in memory in hexadecimal
### - uart0_read_ascii_word    - Read 8 ASCII hex char. from serial and convert to word
### - uart0_terminal           - Absolute minimal terminal with 5 commands
### - uart0_set_rx_int         - Set UART0 RX interrupt
### - uart0_clr_rx_int         - Clear UART0 RX interrupt
### - uart0_enable_fifo        - Enable FIFO for UART0
### - uart0_disable_fifo       - Disable FIFO for UART0
###
### UART1
### - init_uart1               - Initialize UART1 with 8N1
### - uart1_clr_rx_fifo        - Clear RX FIFO from UART1
### - uart1_read_byte          - Read a byte from UART1
### - uart1_write_byte         - Write a byte to UART1
### - uart1_println            - Print a newline
### - uart1_printsp            - Print a space
### - uart1_printus            - Print an underscore character
### - uart1_print_string       - Print a NULL-Byte terminated string to UART1
### - uart1_println_string     - Print a NULL-Byte terminated string + newline to UART1
### - uart1_print_byte_hex     - Print a byte in hex to UART1
### - uart1_println_byte_hex   - Print a byte in hex + newline to UART1
### - uart1_print_2byte_hex    - Print 2 byte (integer) in hex to UART1
### - uart1_println_2byte_hex  - Print 2 byte (integer) in hex + newline to UART1
### - uart1_print_4byte_hex    - Print 4 byte (word) in hex to UART1
### - uart1_println_4byte_hex  - Print 4 byte (word) in hex + newline to UART1
### - uart1_print_byte         - Print a byte to UART1
### - uart1_println_byte       - Print a byte + newline to UART1
### - uart1_print_2byte        - Print 2 byte (integer) to UART1
### - uart1_println_2byte      - Print 2 byte (integer) + newline to UART1
### - uart1_print_4byte        - Print 4 byte (word) to UART1
### - uart1_println_4byte      - Print 4 byte (word) + newline to UART1
### - uart1_println_mem_hex    - Displays bytes in memory in hexadecimal
### - uart1_println_mem_4b_hex - Displays half-words in memory in hexadecimal
### - uart1_println_mem_2b_hex - Displays words in memory in hexadecimal
### - uart1_read_ascii_word    - Read 8 ASCII hex char. from serial and convert to word
### - uart1_terminal           - Absolute minimal terminal with 5 commands
### - uart1_set_rx_int         - Set UART1 RX interrupt
### - uart1_clr_rx_int         - Clear UART1 RX interrupt
### - uart1_enable_fifo        - Enable FIFO for UART1
### - uart1_disable_fifo       - Disable FIFO for UART1
###
### HELPER
### - nibble_2_ascii_hex      - Calculate ASCII hex digit from nibble (4 bit)
### - asciihex_2_dec          - Check if ASCII char. is hex digit and converts to dec.
### - uart0_term_addr         - Helper for the Pico2Terminal program
### - uart1_term_addr         - Helper for the Pico2Terminal program
### - uart1_print_meiea       - Print content of MEIEA (enable array 48 bit)
### - uart1_print_meipa       - Print content of MEIPA (pending array 48 bit)
### - uart1_print_irqsum_p0_s - Print content of IRQSUMMARY_PROC0_SECURE0 register
### - uart1_print_p0_ints     - Print content 4 PROC0_INTS (status) reg. (32*4 GPIO)
### - uart1_println_resets    - Print RESET_DONE register
### - uart1_println_memory_map -Print memory map with labels from linker script

#include "rp2350_definitions.S"

//#define MEM_MAP  /* Uncomment if you want to use the "uart1_println_memory_map" */

# The following preprocessor lines allow to change the baudrate in the main program:

#ifndef UART0_BAUDRATE
  #define UART0 BAUDRATE 115200
#endif

#ifndef UART1_BAUDRATE
  #define UART1 BAUDRATE 1000000
#endif

#if UART0_BAUDRATE == 31250
        .equ M_UART0_IBAUD, M_UART_IBAUD_31250
        .equ M_UART0_FBAUD, M_UART_FBAUD_31250
#elif UART0_BAUDRATE == 115200
        .equ M_UART0_IBAUD, M_UART_IBAUD_115200
        .equ M_UART0_FBAUD, M_UART_FBAUD_115200
#elif UART0_BAUDRATE == 1000000
        .equ M_UART0_IBAUD, M_UART_IBAUD_1M
        .equ M_UART0_FBAUD, M_UART_FBAUD_1M
#elif UART0_BAUDRATE == 2000000
        .equ M_UART0_IBAUD, M_UART_IBAUD_2M
        .equ M_UART0_FBAUD, M_UART_FBAUD_2M
#elif UART0_BAUDRATE == 3000000
        .equ M_UART0_IBAUD, M_UART_IBAUD_3M
        .equ M_UART0_FBAUD, M_UART_FBAUD_3M
#endif

#if UART1_BAUDRATE == 31250
        .equ M_UART1_IBAUD, M_UART_IBAUD_31250
        .equ M_UART1_FBAUD, M_UART_FBAUD_31250
#elif UART1_BAUDRATE == 115200
        .equ M_UART1_IBAUD, M_UART_IBAUD_115200
        .equ M_UART1_FBAUD, M_UART_FBAUD_115200
#elif UART1_BAUDRATE == 1000000
        .equ M_UART1_IBAUD, M_UART_IBAUD_1M
        .equ M_UART1_FBAUD, M_UART_FBAUD_1M
#elif UART1_BAUDRATE == 2000000
        .equ M_UART1_IBAUD, M_UART_IBAUD_2M
        .equ M_UART1_FBAUD, M_UART_FBAUD_2M
#elif UART1_BAUDRATE == 3000000
        .equ M_UART1_IBAUD, M_UART_IBAUD_3M
        .equ M_UART1_FBAUD, M_UART_FBAUD_3M
#endif
        .section .text              # Code section
        .balign 4

/*------ UART0 ---------------------------------------------------------------------*/

/* Subroutine init_uart0
   No parameter
   Initialize UART0 with 8N1
   Init peripheral clock. Deassert UART reset. Set divisor (int part and fraction
   part) for baudrate. Set data format to 8 Bit and enable FIFO. Enable RX, TX and
   UART as a whole. Configure TX and RX GPIO. Clear RX FIFO from UART. */
        .global init_uart0
init_uart0:     m_push_ra_a0___a4
                #jal init_peri_clk  # Init peripheral clock
                jal handle_reset_uart0 # Deassert UART0 reset
                # Set the divisors for the baudrate (integer and fraction)
                li a2, UART0_IBRD
                lw a3, 0(a2)        # Read integer baud register and clear 16 bits
                li a4, ~0xffff
                and a3, a3, a4
                li a4, M_UART0_IBAUD
                or a3, a3, a4       # Set integer divider
                sw a3, 0(a2)        # Write back
                li a2, UART0_FBRD
                lw a3, 0(a2)        # Read fract. baud register and clear 6 bits
                andi a3, a3, ~0x03f
                ori a3, a3, M_UART0_FBAUD # Set fractional divider
                sw a3, 0(a2)        # Set atomic
                # Data format 8N1 and enable FIFO
                li a2, UART0_LCR_H_S
                li a3, (M_UART_LCR_H_8_BIT << 5) | (1 << B_UART_LCR_H_FEN) # 8B FEN=1
                sw a3, 0(a2)        # Set atomic
                # Enable RX, TX and UART as a whole
                li a2, UART0_CR_S   # Load address of UART0_CR_SET
                li a3, (1<<B_UART_CR_RXE) | (1<<B_UART_CR_TXE) | (1<<B_UART_CR_UARTEN)
                sw a3, 0(a2)        # Set atomic
                # Configure TX and RX GPIO
                li a0, M_UART0_TX_PIN
                li a1, M_GPIO_CTRL_FUNCSEL_UART
                jal gpio_set_function # For TX
                li a0, M_UART0_RX_PIN
                jal gpio_set_function # For RX
                # Clear RX FIFO from UART0
                jal uart0_clr_rx_fifo
init_uart0_ret: m_pop_ra_a0___a4
                ret

/* Subroutine uart0_clr_rx_fifo
   No Parameter
   Clear RX FIFO from UART0
   Load UART flag register and check if RX FIFO is empty. If not retreive one
   byte and check again */
        .global uart0_clr_rx_fifo
uart0_clr_rx_fifo: m_push_ra_a1___a3
                li a1, UART0_FR
uart0_crxf_fne: lw a2, 0(a1)        # Load current value of UART flag register
                andi a2, a2, 1 << B_UART_RXFE # Isolate RXFE, if set the FIFO is empty
                bnez a2, uart0_crxf_ret # If set FIFO empty get out
                li a3, UART0_DR
                lw a2, 0(a3)        # Retreive data from FIFO (load data reg.)
                j uart0_crxf_fne
uart0_crxf_ret: m_pop_ra_a1___a3
                ret

/* Subroutine uart0_read_byte
   Return value a0 = Incoming byte
   Read a byte from UART0
   Check flag RX FIFO empty until something arrives. Transfer byte from data register
   to parameter a0 */
        .global uart0_read_byte
uart0_read_byte: m_push_ra_a1_a2
                li a1, UART0_FR
uart0_rb_loop:  lw a2, 0(a1)        # Load current value of UART flag register
                andi a2, a2, 1 << B_UART_RXFE # Isolate RXFE, if set the FIFO is empty
                bnez a2, uart0_rb_loop # If FIFO empty block and check again
                li a1, UART0_DR
                lw a0, 0(a1)        # Data to a0
                m_pop_ra_a1_a2
                ret

/* Subroutine uart0_write_byte
   Parameter a0 = Byte to send
   Write a byte to UART0
   Check flag TX FIFO full. When FIFO is not full we transfer the byte a0 to the data
   register */
        .global uart0_write_byte
uart0_write_byte: m_push_ra_a1_a2
                li a1, UART0_FR
uart0_wb_loop:  lw a2, 0(a1)        # Load current value of UART flag register
                andi a2, a2, 1 << B_UART_TXFF # Isolate TXFF, if set FIFO is full
                bnez a2, uart0_wb_loop # If data in FIFO, we wait until empty to send
                li a1, UART0_DR
                sb a0, 0(a1)        # Store data in UART data register
                m_pop_ra_a1_a2
                ret

/* Subroutine uart0_println, No parameter, Print a newline. */
        .global uart0_println
uart0_println:  m_push_ra_a0
                li a0,'\n'
                jal uart0_write_byte
                m_pop_ra_a0
                ret

/* Subroutine uart0_printsp, No parameter, Print a space. */
        .global uart0_printsp
uart0_printsp:  m_push_ra_a0
                li a0,' '
                jal uart0_write_byte
                m_pop_ra_a0
                ret

/* Subroutine uart0_printus, No parameter, Print an underscore character. */
        .global uart0_printus
uart0_printus:  m_push_ra_a0
                li a0,'_'
                jal uart0_write_byte
                m_pop_ra_a0
                ret

/* Subroutine uart0_print_string
   Parameter a0 = Label (address, pointer) to string
   Write a string (Flash memory) to UART0
   Load the first char of the string and check if NULL. If not write char, increment
   address and load next char. Do this until NULL-Byte. */
        .global uart0_print_string
uart0_print_string: m_push_ra_a0_a1
                mv a1, a0           # save pointer (address) to a1 (a0 needed for jal)
uart0_ps:       lbu a0, 0(a1)       # load byte unsigned from Flash
                beqz a0, uart0_ps_ret # if NULL (0x00) get out
                jal uart0_write_byte # write byte to serial
                addi a1, a1, 1      # increment pointer (address) to next character
                j uart0_ps          # stay in loop until all characters are sent
uart0_ps_ret:   m_pop_ra_a0_a1
                ret

/* Subroutine uart0_println_string
   Parameter a0 = Label (address, pointer) to string
   Add a newline to uart0_print_string. */
        .global uart0_println_string
uart0_println_string: m_push_ra_a0
                jal uart0_print_string
                li a0,'\n'
                jal uart0_write_byte # Print a newline control byte
                m_pop_ra_a0
                ret

/* Subroutine uart0_print_byte_hex
   Parameter a0 = Byte to print
   Print a byte in hexadecimal to UART0
   Split a byte in nibbles, convert the nibble to ASCII and print the character. */
        .global uart0_print_byte_hex
uart0_print_byte_hex: m_push_ra_a0_a1
                mv a1, a0           # Save the byte to a1
                andi a0, a1, 0x0f0  # Mask the highest nibble
                srli a0, a0, 4      # Shift by 4 bit to the right
                jal nibble_2_ascii_hex # Convert nibble to ASCII hex digit
                jal uart0_write_byte # Write byte to UART FIFO
                andi a0, a1, 0x00f  # Mask the lowest nibble
                jal nibble_2_ascii_hex # Convert nibble to ASCII hex digit
                jal uart0_write_byte # Write byte to UART FIFO
                m_pop_ra_a0_a1
                ret

/* Subroutine uart0_println_byte_hex
   Parameter a0 = Byte to print
   Add a newline to uart0_print_byte_hex. */
        .global uart0_println_byte_hex
uart0_println_byte_hex: m_push_ra_a0
                jal uart0_print_byte_hex
                li a0,'\n'
                jal uart0_write_byte # Print a newline control byte
                m_pop_ra_a0
                ret

/* Subroutine uart0_print_2byte_hex
   Parameter a0 = 2 bytes (integer) to print
   Print integer (2 bytes) in hexadecimal to UART0
   Shift (by 8) and mask the higher Byte (MSB) and print it, then mask the lower byte
   (LSB) and print it. */
        .global uart0_print_2byte_hex
uart0_print_2byte_hex: m_push_ra_a0_a1
                mv a1, a0           # Save the 2 byte to a1
                srli a0, a1, 8      # Shift MSB by 8 bit to the right
                andi a0, a0, 0x0ff  # Mask MSB
                jal uart0_print_byte_hex # Print MSB
                andi a0, a1, 0x0ff  # Mask LSB
                jal uart0_print_byte_hex # Print LSB
                m_pop_ra_a0_a1
                ret

/* Subroutine uart0_println_2byte_hex
   Parameter a0 = 2 bytes (integer) to print
   Add a newline to uart0_print_2byte_hex. */
        .global uart0_println_2byte_hex
uart0_println_2byte_hex: m_push_ra_a0
                jal uart0_print_2byte_hex
                li a0,'\n'
                jal uart0_write_byte # Print a newline control byte
                m_pop_ra_a0
                ret

/* Subroutine uart0_print_4byte_hex
   Parameter a0 = 4 bytes (word) to print
   Print word (4 bytes) in hexadecimal to UART0
   Shift (by 16) the two higher Bytes and print them. Add a spacing character (_) and
   print the lower two bytes */
        .global uart0_print_4byte_hex
uart0_print_4byte_hex: m_push_ra_a0_a1
                mv a1, a0           # Save the 4 byte to a1
                srli a0, a1, 16     # Shift (by 16) the two higher Bytes
                jal uart0_print_2byte_hex # Print two highest bytes
                li a0,'_'           # Print a spacing character
                jal uart0_write_byte
                mv a0, a1
                jal uart0_print_2byte_hex # Print two lowest bytes
                m_pop_ra_a0_a1
                ret

/* Subroutine uart0_println_4byte_hex
   Parameter a0 = 4 bytes (word) to print
   Add a newline to uart0_print_4byte_hex. */
        .global uart0_println_4byte_hex
uart0_println_4byte_hex: m_push_ra_a0
                jal uart0_print_4byte_hex
                li a0,'\n'
                jal uart0_write_byte # Print a newline control byte
                m_pop_ra_a0
                ret

/* Subroutine uart0_print_byte
   Parameter a0 = Byte to print
   Print a byte in decimal to UART0
   Split a byte in digits with division and modulo and print digits (ASCII). */
        .global uart0_print_byte
uart0_print_byte: m_push_ra_a0___a2
                mv a2, a0           # Save byte to a2
                li a1, 100
                divu a0, a2, a1     # Byte/100
                addi a0, a0, 0x30
                jal uart0_write_byte # Write highest digit
                remu a2, a2, a1     # Byte%100, Remainder1 to a2
                li a1, 10
                divu a0, a2, a1     # Remainder1/10
                addi a0, a0, 0x30
                jal uart0_write_byte # Write middle digit
                remu a0, a2, a1     # Remainder1%10, Remainder2 to a0
                addi a0, a0, 0x30
                jal uart0_write_byte # Write last digit
                m_pop_ra_a0___a2
                ret

/* Subroutine uart0_println_byte
   Parameter a0 = Byte to print
   Add a newline to uart0_print_byte. */
        .global uart0_println_byte
uart0_println_byte: m_push_ra_a0
                jal uart0_print_byte
                li a0,'\n'
                jal uart0_write_byte # Print a newline control byte
                m_pop_ra_a0
                ret

/* Subroutine uart0_print_2byte
   Parameter a0 = 2 bytes (integer) to print
   Print integer (2 bytes) in decimal to UART0
   Split an integer in digits with division and modulo and print digits (ASCII). */
        .global uart0_print_2byte
uart0_print_2byte: m_push_ra_a0___a2
                mv a2, a0           # Save int to a2
                li a1, 10000
                divu a0, a2, a1     # Integer/10000
                addi a0, a0, 0x30
                jal uart0_write_byte # Write highest digit
                remu a2, a2, a1     # Integer%10000, Remainder1 to a2
                li a1, 1000
                divu a0, a2, a1     # Remainder1/1000
                addi a0, a0, 0x30
                jal uart0_write_byte # Write second highest digit
                remu a0, a2, a1     # Remainder1%1000, Remainder2 (3 digit) to a0
                jal uart0_print_byte # Write last 3 digits
                m_pop_ra_a0___a2
                ret

/* Subroutine uart0_println_2byte
   Parameter a0 = 2 bytes (integer) to print
   Add a newline to uart0_println_2byte. */
        .global uart0_println_2byte
uart0_println_2byte: m_push_ra_a0
                jal uart0_print_2byte
                li a0,'\n'
                jal uart0_write_byte # Print a newline control byte
                m_pop_ra_a0
                ret

/* Subroutine uart0_print_4byte
   Parameter a0 = 4 bytes (word) to print
   Print word (4 bytes) in decimal to UART0
   Split a word in 2 with division and modulo and print the 2 halfs (ASCII). */
        .global uart0_print_4byte
uart0_print_4byte: m_push_ra_a0___a2
                mv a2, a0           # Save word to a2
                li a1, 100000
                divu a0, a2, a1     # Word/100000
                jal uart0_print_2byte # Write highest half (5 digit)
                remu a0, a2, a1     # Byte%100000, Remainder1 (5 digit) to a0
                jal uart0_print_2byte # Write highest half (5 digit)
                m_pop_ra_a0___a2
                ret

/* Subroutine uart0_println_4byte
   Parameter a0 = 4 bytes to print
   Add a newline to uart0_print_4byte. */
        .global uart0_println_4byte
uart0_println_4byte: m_push_ra_a0
                jal uart0_print_4byte
                li a0,'\n'
                jal uart0_write_byte # Print a newline control byte
                m_pop_ra_a0
                ret

/* Subroutine uart0_println_mem_hex
   Parameter a0 = Address (pointer) to memory start
   Parameter a1 = Number of bytes to display
   Displays (serial output) the bytes in memory in hexadecimal from a start address
   to a stop address. A constant called `M_UART_TERM_BR` (bytes in a row) gives the
   number of bytes printed in a row. */
        .global uart0_println_mem_hex
uart0_println_mem_hex: m_push_ra_a0___a4
                mv a4, a0           # Save start address to a4
                addi a1, a1, -1     # Number of byte -1
                add a1, a1, a4      # Calculate stop address
                li a2, M_UART_TERM_BR # Bytes/row in a2
                j uart0_pm_1line    # Ignore first newline
uart0_pm_loop1: li a0, '\n'         # Print newline
                jal uart0_write_byte
uart0_pm_1line: li a3, 0            # Here we start a new row! Clear byte counter (a3)
                mv a0, a4           # Restore address to a0
                jal uart0_print_4byte_hex # Print address (e.g. "1000018D: ")
                li a0, ':'          # Print colon
                jal uart0_write_byte
                li a0, ' '          # Print space
                jal uart0_write_byte
uart0_pm_loop2: addi a3, a3, 1      # Loop2 writes bytes of a row, incr. byte counter
                lb a0, 0(a4)        # Load byte and print it
                jal uart0_print_byte_hex
                li a0, ' '          # Give us some space
                jal uart0_write_byte
                addi a4, a4, 1      # Increment address
                bgt a4, a1, uart0_pm_ret # If addr. is bigger than stop address leave
                beq a3,a2, uart0_pm_loop1 # If max bytes/row restart loop1
                j uart0_pm_loop2    # Stay in loop 2
uart0_pm_ret:   li a0, '\n'         # Print newline
                jal uart0_write_byte
                m_pop_ra_a0___a4
                ret

/* Subroutine uart0_println_mem_4b_hex
   Parameter a0 = Address (pointer) to memory start
   Parameter a1 = Number of bytes to display
   Displays (serial output) the bytes in memory in hexadecimal from a start address
   to a stop address in groups of 4 (words). A constant called `M_UART_TERM_WR`
   (words in a row) gives the number of words printed in a row. */
        .global uart0_println_mem_4b_hex
uart0_println_mem_4b_hex: m_push_ra_a0___a4
                mv a4, a0           # Save address to a4
                addi a1, a1, -1     # Number of byte -1
                add a1, a1, a4      # Calculate stop address
                li a2,  M_UART_TERM_WR # Words/row in a2
                j uart0_pm4b_1li    # Ignore first newline
uart0_pm4b_lo1: li a0, '\n'         # Print newline
                jal uart0_write_byte
uart0_pm4b_1li: li a3, 0            # Here we start a new row! Clear byte counter (a3)
                mv a0, a4           # # Restore address to a0
                jal uart0_print_4byte_hex # Print address (e.g. "10000180: ")
                li a0, ':'          # Print colon
                jal uart0_write_byte
                li a0, ' '          # Print space
                jal uart0_write_byte
uart0_pm4b_lo2: addi a3, a3, 1      # Loop2 writes words of a row, incr. word counter
                lw a0, 0(a4)        # Load word and print it
                jal uart0_print_4byte_hex
                li a0, ' '          # Print space
                jal uart0_write_byte
                addi a4, a4, 4      # Address = address + 4
                bgt a4, a1, uart0_pm4b_ret # If addr. is bigger than stop addr. leave
                beq a3,a2, uart0_pm4b_lo1 # If max. words/row restart loop1
                j uart0_pm4b_lo2    # Stay in loop 2
uart0_pm4b_ret: li a0, '\n'         # Print newline
                jal uart0_write_byte
                m_pop_ra_a0___a4
                ret

/* Subroutine uart0_println_mem_2b_hex
   Parameter a0 = Address (pointer) to memory start
   Parameter a1; Number of bytes to display
   Displays (serial output) the bytes in memory in hexadecimal from a start address
   to a stop address in groups of 2 (half-words). A constant called `M_UART_TERM_HR`
   (half-words in a row) gives the number of doublebyte printed in a row. */
        .global uart0_println_mem_2b_hex
uart0_println_mem_2b_hex: m_push_ra_a0___a4
                mv a4, a0           # Save start address to a4
                addi a1, a1, -1     # Number of byte -1
                add a1, a1, a4      # Calculate stop address
                li a2,  M_UART_TERM_HR # Half-words/row in a2
                j uart0_pm2b_1li    # Ignore first newline
uart0_pm2b_lo1: li a0, '\n'         # Print newline
                jal uart0_write_byte
uart0_pm2b_1li: li a3, 0            # Here we start a new row! Clear hw counter (a3)
                mv a0, a4           # Restore address to a0
                jal uart0_print_4byte_hex # Print address (e.g. "1000018D: ")
                li a0, ':'          # Print colon
                jal uart0_write_byte
                li a0, ' '          # Print space
                jal uart0_write_byte
uart0_pm2b_lo2: addi a3, a3, 1      # Loop2 writes bytes of a row, incr. hw counter
                lh a0, 0(a4)        # Load half-word and print it
                jal uart0_print_2byte_hex
                li a0, ' '          # Print space
                jal uart0_write_byte
                addi a4, a4, 2      # Address = address + 2
                bgt a4, a1, uart0_pm2b_ret # If addr. is bigger than stop addr. leave
                beq a3,a2, uart0_pm2b_lo1 # If max. half-words/row restart loop1
                j uart0_pm2b_lo2    # Stay in loop 2
uart0_pm2b_ret: li a0, '\n'         # Print newline
                jal uart0_write_byte
                m_pop_ra_a0___a4
                ret

/* Subroutine uart0_read_ascii_word
   Return value a0 = Word
   Read 8 ASCII hex character from serial an convert them to a word
   This is a blocking routine. I reads 8 ASCII character and validates them if they are
   hexadecimal numbers (or sends an error) and return the word in a0. */
        .global uart0_read_ascii_word
uart0_read_ascii_word: m_push_ra_a1___a4
                li a3, 32           # Set address counter to 32 (8 nibble)
                li a4, 0            # Variable that collects the 8 byte
uart0_raw_loop: jal uart0_read_byte # Read one byte
                jal uart0_write_byte # Echo the character
                jal asciihex_2_dec   # Convert character to decimal number
                li a1, -1            # Check for error
                beq a0, a1, uart0_raw_ret # If error, get out
                addi a3, a3, -4     # Decrement counter
                sll a0, a0, a3      # Shift the number to the right place
                or a4, a4, a0       # OR it with the collector variable
                bnez a3, uart0_raw_loop
                mv a0, a4           # Copy the collector variable to the return value
uart0_raw_ret:  m_pop_ra_a1___a4
                ret

/* Subroutine uart0_terminal
   No parameter
   Absolute minimal terminal with 5 commands. */
        .global uart0_terminal
uart0_terminal: m_push_ra_a0_a1
                jal uart0_read_byte # Read byte and jump accordingly
                li a1,'h'
                beq a0, a1, uart0_term_help
                li a1,'r'
                beq a0, a1, uart0_term_reg
                li a1,'m'
                beq a0, a1, uart0_term_memb
                li a1,'i'
                beq a0, a1, uart0_term_memi
                li a1,'w'
                beq a0, a1, uart0_term_memw
                j uart0_term_ret
uart0_term_help: jal uart0_write_byte # Echo 'h' and print help text
                la a0, text_help
                jal uart0_print_string
                j uart0_term_ret
uart0_term_reg: jal uart0_term_addr # Get and print the address
                li a1, -1
                beq a0, a1, uart0_term_ret # If error, get out
                mv a1, a0           # Copy address and get content
                lw a0, 0(a1)
                jal uart0_println_4byte_hex # Print content of register
                j uart0_term_ret
uart0_term_memb: jal uart0_term_addr # Get and print the address + newline
                jal uart0_println
                li a1, -1
                beq a0, a1, uart0_term_ret # If error, get out
                li a1, M_UART_TERM_LB
                jal uart0_println_mem_hex # Print M_UART_TERM_LB bytes
                j uart0_term_ret
uart0_term_memi: jal uart0_term_addr # Get and print the address + newline
                jal uart0_println
                li a1, -1
                beq a0, a1, uart0_term_ret # If error, get out
                li a1, M_UART_TERM_LW
                jal uart0_println_mem_2b_hex # Print M_UART_TERM_LW half-words
                j uart0_term_ret
uart0_term_memw: jal uart0_term_addr # Get and print the address + newline
                jal uart0_println
                li a1, -1
                beq a0, a1, uart0_term_ret # If error, get out
                li a1, M_UART_TERM_LW
                jal uart0_println_mem_4b_hex # Print M_UART_TERM_LW words
uart0_term_ret: m_pop_ra_a0_a1
                ret

/* Subroutine uart0_set_rx_int
   No parameter
   Set UART0 RX interrupt (RXIM) in UART0 Mask Set/Clr register UARTIMSC */
        .global uart0_set_rx_int    # Make visible to linker (if needed)
uart0_set_rx_int: m_push_ra_a1_a2
                li a1, UART0_IMSC_S # UART0 Interrupt Mask SET (atomic)
                li a2, 1 <<  B_UART_RXIM # Mask for RX Interrupt
                sw a2, 0(a1)        # Set UART0 RX interrupt
                m_pop_ra_a1_a2
                ret

/* Subroutine uart0_clr_rx_int
   No parameter
   Clear UART0 RX interrupt (RXIM) in UART0 Mask Set/Clr register UARTIMSC */
        .global uart0_clr_rx_int      # Make visible to linker (if needed)
uart0_clr_rx_int: m_push_ra_a1_a2
                li a1, UART0_IMSC_C # UART0 Interrupt Mask CLR (atomic)
                li a2, 1 <<  B_UART_RXIM # Mask for RX Interrupt
                sw a2, 0(a1)        # Clear UART0 RX interrupt
                m_pop_ra_a1_a2
                ret

/* Subroutine uart0_enable_fifo
   No parameter
   Enable FIFO for UART0 */
        .global uart0_enable_fifo   # Make visible to linker (if needed)
uart0_enable_fifo:  m_push_ra_a0_a1
                li a0, UART0_LCR_H_S
                li a1, 1 << B_UART_LCR_H_FEN
                sw a1, 0(a0)
                m_pop_ra_a0_a1
                ret

/* Subroutine uart0_disable_fifo
   No parameter
   Disable FIFO for UART0 */
        .global uart0_disable_fifo   # Make visible to linker (if needed)
uart0_disable_fifo:  m_push_ra_a0_a1
                li a0, UART0_LCR_H_C
                li a1, 1 << B_UART_LCR_H_FEN
                sw a1, 0(a0)
                m_pop_ra_a0_a1
                ret


/*------ UART1 ---------------------------------------------------------------------*/

/* Subroutine init_uart1
   No parameter
   Initialize UART0 with 8N1
   Init periperial clock. Deassert UART reset. Set divisor (int part and fraction
   part) for baudrate. Set data format to 8 Bit and enable FIFO. Enable RX, TX and
   UART as a whole. Configure TX and RX GPIO. Clear RX FIFO from UART. */
   .global init_uart1
init_uart1:     m_push_ra_a0___a4
                #jal init_peri_clk  # Init peripheral clock
                jal handle_reset_uart1 # Deassert UART1 reset
                # Set the divisors for the baudrate (integer and fraction)
                li a2, UART1_IBRD
                lw a3, 0(a2)        # Read integer baud register and clear 16 bits
                li a4, ~0xffff
                and a3, a3, a4
                li a4, M_UART1_IBAUD
                or a3, a3, a4       # Set integer divider
                sw a3, 0(a2)        # Write back
                li a2, UART1_FBRD
                lw a3, 0(a2)        # Read fract. baud register and clear 6 bits
                andi a3, a3, ~0x03f # Clear 16 bits
                ori a3, a3, M_UART1_FBAUD # Set fractional divider
                sw a3, 0(a2)        # Set atomic
                # Data format 8N1 and enable FIFO
                li a2, UART1_LCR_H_S
                li a3, (M_UART_LCR_H_8_BIT << 5) | (1 << B_UART_LCR_H_FEN) # 8B FEN=1
                sw a3, 0(a2)        # Set atomic
                # Enable RX, TX and UART as a whole
                li a2, UART1_CR_S   # Load address of UART1_CR_SET
                li a3, (1<<B_UART_CR_RXE) | (1<<B_UART_CR_TXE) | (1<<B_UART_CR_UARTEN)
                sw a3, 0(a2)        # Set atomic
                # Configure TX and RX GPIO
                li a0, M_UART1_TX_PIN
                li a1, M_GPIO_CTRL_FUNCSEL_UART
                jal gpio_set_function # for TX
                li a0, M_UART1_RX_PIN
                jal gpio_set_function # for RX
                # Clear RX FIFO from UART0
                jal uart1_clr_rx_fifo
init_uart1_ret: m_pop_ra_a0___a4
                ret

/* Subroutine uart1_clr_rx_fifo
   No Parameter
   Clear RX FIFO from UART1
   Load UART flag register and check if RX FIFO is empty. If not retreive one
   byte and check again */
        .global uart1_clr_rx_fifo
uart1_clr_rx_fifo: m_push_ra_a1___a3
                li a1, UART1_FR
uart1_crxf_fne: lw a2, 0(a1)        # Load current value of UART flag register
                andi a2, a2, 1 << B_UART_RXFE # Isolate RXFE, if set the FIFO is empty
                bnez a2, uart1_crxf_ret # If set FIFO empty get out
                li a3, UART1_DR
                lw a2, 0(a3)        # Retreive data from FIFO (load data reg.)
                j uart1_crxf_fne
uart1_crxf_ret: m_pop_ra_a1___a3
                ret

/* Subroutine uart1_read_byte
   Return value a0 = Incoming byte
   Read a byte from UART1
   Check flag RX FIFO empty until something arrives. Transfer byte from data register
   to parameter a0 */
        .global uart1_read_byte
uart1_read_byte: m_push_ra_a1_a2
                li a1, UART1_FR
uart1_rb_loop:  lw a2, 0(a1)        # Load current value of UART flag register
                andi a2, a2, 1 << B_UART_RXFE # isolate RXFE, if set the FIFO is empty
                bnez a2, uart1_rb_loop # If FIFO empty, block and check again
                li a1, UART1_DR
                lw a0, 0(a1)        # Data to a0
                m_pop_ra_a1_a2
                ret

/* Subroutine uart1_write_byte
   Parameter a0 = Byte to send
   Write a byte to UART1
   Check flag TX FIFO full. When FIFO is not full we transfer the byte a0 to the data
   register */
        .global uart1_write_byte
uart1_write_byte: m_push_ra_a1_a2
                li a1, UART1_FR
uart1_wb_loop:  lw a2, 0(a1)        # Load current value of UART flag register
                andi a2, a2, 1 << B_UART_TXFF # Isolate TXFF, if set FIFO is full
                bnez a2, uart1_wb_loop # If data in FIFO, we wait until empty to send
                li a1, UART1_DR
                sb a0, 0(a1)        # Store data in UART data register
                m_pop_ra_a1_a2
                ret

/* Subroutine uart1_println, No parameter, Print a newline */
        .global uart1_println
uart1_println:  m_push_ra_a0
                li a0,'\n'
                jal uart1_write_byte
                m_pop_ra_a0
                ret

/* Subroutine uart1_printsp, No parameter, Print a space */
        .global uart1_printsp
uart1_printsp:  m_push_ra_a0
                li a0,' '
                jal uart1_write_byte
                m_pop_ra_a0
                ret

/* Subroutine uart1_printus, No parameter, Print an underscore character */
        .global uart1_printus
uart1_printus:  m_push_ra_a0
                li a0,'_'
                jal uart1_write_byte
                m_pop_ra_a0
                ret

/* Subroutine uart1_print_string
   Parameter a0 = Label (address, pointer) to string
   Write a string (Flash memory) to UART0
   Load the first char of the string and check if NULL. If not write char, increment
   address and load next char. Do this until NULL-Byte */
        .global uart1_print_string
uart1_print_string: m_push_ra_a0_a1
                mv a1, a0           # save pointer (address) to a1 (a0 needed for jal)
uart1_ps:       lbu a0, 0(a1)       # load byte unsigned from Flash
                beqz a0, uart1_ps_ret # if NULL (0x00) get out
                jal uart1_write_byte # write byte to serial
                addi a1, a1, 1      # increment pointer (address) to next character
                j uart1_ps          # stay in loop until all characters are sent
uart1_ps_ret:   m_pop_ra_a0_a1
                ret

/* Subroutine uart1_println_string
   Parameter a0 = Label (address, pointer) to string
   Add a newline to uart1_print_string */
        .global uart1_println_string
uart1_println_string: m_push_ra_a0
                jal uart1_print_string
                li a0,'\n'
                jal uart1_write_byte # Print a newline control byte
                m_pop_ra_a0
                ret

/* Subroutine uart1_print_byte_hex
   Parameter a0 = Byte to print
   Print a byte in hexadecimal to UART1
   Split a byte in nibbles, convert the nibble to ASCII and print the character */
        .global uart1_print_byte_hex
uart1_print_byte_hex: m_push_ra_a0_a1
                mv a1, a0           # Save the byte to a1
                andi a0, a1, 0x0f0  # Mask the highest nibble
                srli a0, a0, 4      # Shift by 4 bit to the right
                jal nibble_2_ascii_hex # Convert nibble to ASCII hex digit
                jal uart1_write_byte # Write byte to UART FIFO
                andi a0, a1, 0x00f  # Mask the lowest nibble
                jal nibble_2_ascii_hex # Convert nibble to ASCII hex digit
                jal uart1_write_byte # Write byte to UART FIFO
                m_pop_ra_a0_a1
                ret

/* Subroutine uart1_println_byte_hex
   Parameter a0 = Byte to print
   Add a newline to uart1_print_byte_hex */
        .global uart1_println_byte_hex
uart1_println_byte_hex: m_push_ra_a0
                jal uart1_print_byte_hex
                li a0,'\n'
                jal uart1_write_byte # Print a newline control byte
                m_pop_ra_a0
                ret

/* Subroutine uart1_print_2byte_hex
   Parameter a0 = 2 bytes (integer) to print
   Print integer (2 bytes) in hexadecimal to UART1
   Shift (by 8) and mask the higher Byte (MSB) and print it, then mask the lower byte
   (LSB) and print it */
        .global uart1_print_2byte_hex
uart1_print_2byte_hex: m_push_ra_a0_a1
                mv a1, a0           # Save the 2 byte to a1
                srli a0, a1, 8      # Shift MSB by 8 bit to the right
                andi a0, a0, 0x0ff  # Mask MSB
                jal uart1_print_byte_hex # Print MSB
                andi a0, a1, 0x0ff  # Mask LSB
                jal uart1_print_byte_hex # Print LSB
                m_pop_ra_a0_a1
                ret

/* Subroutine uart1_println_2byte_hex
   Parameter a0 = 2 bytes (integer) to print
   Add a newline to uart1_print_2byte_hex */
        .global uart1_println_2byte_hex
uart1_println_2byte_hex: m_push_ra_a0
                jal uart1_print_2byte_hex
                li a0,'\n'
                jal uart1_write_byte # Print a newline control byte
                m_pop_ra_a0
                ret

/* Subroutine uart1_print_4byte_hex
   Parameter a0 = 4 bytes (word) to print
   Print word (4 bytes) in hexadecimal to UART1
   Shift (by 16) the two higher Bytes and print them. Add a spacing character (_) and
   print the lower two bytes */
        .global uart1_print_4byte_hex
uart1_print_4byte_hex: m_push_ra_a0_a1
                mv a1, a0           # Save the 4 byte to a1
                srli a0, a1, 16     # Shift (by 16) the two higher Bytes
                jal uart1_print_2byte_hex # Print two highest bytes
                li a0,'_'           # Print a spacing character
                jal uart1_write_byte
                mv a0, a1
                jal uart1_print_2byte_hex # Print two lowest bytes
                m_pop_ra_a0_a1
                ret

/* Subroutine uart1_println_4byte_hex
   Parameter a0 = 4 bytes (word) to print
   Add a newline to uart1_print_4byte_hex */
        .global uart1_println_4byte_hex
uart1_println_4byte_hex: m_push_ra_a0
                jal uart1_print_4byte_hex
                li a0,'\n'
                jal uart1_write_byte # Print a newline control byte
                m_pop_ra_a0
                ret

/* Subroutine uart1_print_byte
   Parameter a0 = Byte to print
   Print a byte in decimal to UART1
   Split a byte in digits with division and modulo and print digits (ASCII) */
        .global uart1_print_byte
uart1_print_byte: m_push_ra_a0___a2
                mv a2, a0           # Save byte to a2
                li a1, 100
                divu a0, a2, a1     # Byte/100
                addi a0, a0, 0x30
                jal uart1_write_byte # Write highest digit
                remu a2, a2, a1     # Byte%100, Remainder1 to a2
                li a1, 10
                divu a0, a2, a1     # Remainder1/10
                addi a0, a0, 0x30
                jal uart1_write_byte # Write middle digit
                remu a0, a2, a1     # Remainder1%10, Remainder2 to a0
                addi a0, a0, 0x30
                jal uart1_write_byte # Write last digit
                m_pop_ra_a0___a2
                ret

/* Subroutine uart1_println_byte
   Parameter a0 = Byte to print
   Add a newline to uart1_print_byte */
        .global uart1_println_byte
uart1_println_byte: m_push_ra_a0
                jal uart1_print_byte
                li a0,'\n'
                jal uart1_write_byte # Print a newline control byte
                m_pop_ra_a0
                ret

/* Subroutine uart1_print_2byte
   Parameter a0 = 2 bytes (integer) to print
   Print integer (2 bytes) in decimal to UART1
   Split an integer in digits with division and modulo and print digits (ASCII) */
        .global uart1_print_2byte
uart1_print_2byte: m_push_ra_a0___a2
                mv a2, a0           # Save int to a2
                li a1, 10000
                divu a0, a2, a1     # Integer/10000
                addi a0, a0, 0x30
                jal uart1_write_byte # Write highest digit
                remu a2, a2, a1     # Integer%10000, Remainder1 to a2
                li a1, 1000
                divu a0, a2, a1     # Remainder1/1000
                addi a0, a0, 0x30
                jal uart1_write_byte # Write second highest digit
                remu a0, a2, a1     # Remainder1%1000, Remainder2 (3 digit) to a0
                jal uart1_print_byte # Write last 3 digits
                m_pop_ra_a0___a2
                ret

/* Subroutine uart1_print_2byte
   Parameter a0 = 2 bytes (integer) to print
   Add a newline to uart1_print_2byte */
        .global uart1_println_2byte
uart1_println_2byte: m_push_ra_a0
                jal uart1_print_2byte
                li a0,'\n'
                jal uart1_write_byte # Print a newline control byte
                m_pop_ra_a0
                ret

/* Subroutine uart1_print_4byte
   Parameter a0 = 4 bytes (word) to print
   Print word (4 bytes) in decimal to UART1
   Split a word in 2 with division and modulo and print the 2 halfs (ASCII) */
        .global uart1_print_4byte
uart1_print_4byte: m_push_ra_a0___a2
                mv a2, a0           # Save word to a2
                li a1, 100000
                divu a0, a2, a1     # Word/100000
                jal uart1_print_2byte # Write highest half (5 digit)
                remu a0, a2, a1     # Byte%100000, Remainder1 (5 digit) to a0
                jal uart1_print_2byte # Write highest half (5 digit)
                m_pop_ra_a0___a2
                ret

/* Subroutine uart1_println_4byte
   Parameter a0 = 4 bytes (word) to print
   Add a newline to uart1_print_4byte */
        .global uart1_println_4byte
uart1_println_4byte: m_push_ra_a0
                jal uart1_print_4byte
                li a0,'\n'
                jal uart1_write_byte # Print a newline control byte
                m_pop_ra_a0
                ret

/* Subroutine uart1_println_mem_hex
   Parameter a0 = Address (pointer) to memory start
   Parameter a1 = Number of bytes to display
   Displays (serial output) the bytes in memory in hexadecimal from a start address
   to a stop address. A constant called `M_UART_TERM_BR` (bytes in a row) gives the
   number of bytes printed in a row. */
        .global uart1_println_mem_hex
uart1_println_mem_hex: m_push_ra_a0___a4
                mv a4, a0           # Save start address to a4
                addi a1, a1, -1     # Number of byte -1
                add a1, a1, a4      # Calculate stop address
                li a2, M_UART_TERM_BR # Bytes/row in a2
                j uart1_pm_1line    # Ignore first newline
uart1_pm_loop1: li a0, '\n'         # Print newline
                jal uart1_write_byte
uart1_pm_1line: li a3, 0            # Here we start a new row! Clear byte counter (a3)
                mv a0, a4           # Restore address to a0
                jal uart1_print_4byte_hex # Print address (e.g. "1000018D: ")
                li a0, ':'          # Print colon
                jal uart1_write_byte
                li a0, ' '          # Print space
                jal uart1_write_byte
uart1_pm_loop2: addi a3, a3, 1      # Loop2 writes bytes of a row, incr. byte counter
                lb a0, 0(a4)        # Load byte and print it
                jal uart1_print_byte_hex
                li a0, ' '          # Give us some space
                jal uart1_write_byte
                addi a4, a4, 1      # Increment address
                bgt a4, a1, uart1_pm_ret # If addr. is bigger than stop address leave
                beq a3,a2, uart1_pm_loop1 # If max bytes/row restart loop1
                j uart1_pm_loop2    # Stay in loop 2
uart1_pm_ret:   li a0, '\n'         # Print newline
                jal uart1_write_byte
                m_pop_ra_a0___a4
                ret

/* Subroutine uart1_println_mem_4b_hex
   Parameter a0 = Address (pointer) to memory start
   Parameter a1 = Number of bytes to display
   Displays (serial output) the bytes in memory in hexadecimal from a start address
   to a stop address in groups of 4 (words). A constant called `M_UART_TERM_WR`
   (words in a row) gives the number of words printed in a row. */
        .global uart1_println_mem_4b_hex
uart1_println_mem_4b_hex: m_push_ra_a0___a4
                mv a4, a0           # Save address to a4
                addi a1, a1, -1     # Number of byte -1
                add a1, a1, a4      # Calculate stop address
                li a2,  M_UART_TERM_WR # Words/row in a2
                j uart1_pm4b_1li    # Ignore first newline
uart1_pm4b_lo1: li a0, '\n'         # Print newline
                jal uart1_write_byte
uart1_pm4b_1li: li a3, 0          # Here we start a new row! Clear byte counter (a3)
                mv a0, a4           # # Restore address to a0
                jal uart1_print_4byte_hex # Print address (e.g. "10000180: ")
                li a0, ':'          # Print colon
                jal uart1_write_byte
                li a0, ' '          # Print space
                jal uart1_write_byte
uart1_pm4b_lo2: addi a3, a3, 1      # Loop2 writes words of a row, incr. word counter
                lw a0, 0(a4)        # Load word and print it
                jal uart1_print_4byte_hex
                li a0, ' '          # Print space
                jal uart1_write_byte
                addi a4, a4, 4      # Address = address + 4
                bgt a4, a1, uart1_pm4b_ret # If addr. is bigger than stop addr. leave
                beq a3,a2, uart1_pm4b_lo1 # If max. words/row restart loop1
                j uart1_pm4b_lo2    # Stay in loop 2
uart1_pm4b_ret: li a0, '\n'         # Print newline
                jal uart1_write_byte
                m_pop_ra_a0___a4
                ret

/* Subroutine uart1_println_mem_2b_hex
   Parameter a0 = Address (pointer) to memory start
   Parameter a1 = Number of bytes to display
   Displays (serial output) the bytes in memory in hexadecimal from a start address
   to a stop address in groups of 2 (half-words). A constant called `M_UART_TERM_HR`
   stores the number of half-words in a row. */
        .global uart1_println_mem_2b_hex
uart1_println_mem_2b_hex: m_push_ra_a0___a4
                mv a4, a0           # Save start address to a4
                addi a1, a1, -1     # Number of byte -1
                add a1, a1, a4      # Calculate stop address
                li a2,  M_UART_TERM_HR # Half-words/row in a2
                j uart1_pm2b_1li    # Ignore first newline
uart1_pm2b_lo1: li a0, '\n'         # Print newline
                jal uart1_write_byte
uart1_pm2b_1li: li a3, 0            # Here we start a new row! Clear hw counter (a3)
                mv a0, a4           # Restore address to a0
                jal uart1_print_4byte_hex # Print address (e.g. "1000018D: ")
                li a0, ':'          # Print colon
                jal uart1_write_byte
                li a0, ' '          # Print space
                jal uart1_write_byte
uart1_pm2b_lo2: addi a3, a3, 1      # Loop2 writes bytes of a row, incr. hw counter
                lh a0, 0(a4)        # Load half-word and print it
                jal uart1_print_2byte_hex
                li a0, ' '          # Print space
                jal uart1_write_byte
                addi a4, a4, 2      # Address = address + 2
                bgt a4, a1, uart1_pm2b_ret # If addr. is bigger than stop addr. leave
                beq a3,a2, uart1_pm2b_lo1 # If max. half-words/row restart loop1
                j uart1_pm2b_lo2    # Stay in loop 2
uart1_pm2b_ret: li a0, '\n'         # Print newline
                jal uart1_write_byte
                m_pop_ra_a0___a4
                ret

/* Subroutine uart1_read_ascii_word
   Return value a0 = Word
   Read 8 ASCII hex character from serial an convert them to a word
   This is a blocking routine. I reads 8 ASCII character and validates them if they are
   hexadecimal numbers (or sends an error) and return the word in a0. */
        .global uart1_read_ascii_word
uart1_read_ascii_word: m_push_ra_a1___a4
                li a3, 32           # Set address counter to 32 (8 nibble)
                li a4, 0            # Variable that collects the 8 byte
uart1_raw_loop: jal uart1_read_byte # Read one byte
                jal uart1_write_byte # Echo the character
                jal asciihex_2_dec   # Convert character to decimal number
                li a1, -1            # Check for error
                beq a0, a1, uart1_raw_ret # If error, get out
                addi a3, a3, -4     # Decrement counter
                sll a0, a0, a3      # Shift the number to the right place
                or a4, a4, a0       # OR it with the collector variable
                bnez a3, uart1_raw_loop
                mv a0, a4           # Copy the collector variable to the return value
uart1_raw_ret:  m_pop_ra_a1___a4
                ret

/* Subroutine uart1_terminal
   No parameter
   Absolute minimal terminal with 5 commands. */
        .global uart1_terminal
uart1_terminal: m_push_ra_a0_a1
                jal uart1_read_byte # Read byte and jump accordingly
                li a1,'h'
                beq a0, a1, uart1_term_help
                li a1,'r'
                beq a0, a1, uart1_term_reg
                li a1,'m'
                beq a0, a1, uart1_term_memb
                li a1,'i'
                beq a0, a1, uart1_term_memi
                li a1,'w'
                beq a0, a1, uart1_term_memw
                j uart1_term_ret
uart1_term_help: jal uart1_write_byte # Echo 'h' and print help text
                la a0, text_help
                jal uart1_print_string
                j uart1_term_ret
uart1_term_reg: jal uart1_term_addr # Get and print the address
                li a1, -1
                beq a0, a1, uart1_term_ret # If error, get out
                mv a1, a0           # Copy address and get content
                lw a0, 0(a1)
                jal uart1_println_4byte_hex # Print content of register
                j uart1_term_ret
uart1_term_memb: jal uart1_term_addr # Get and print the address + newline
                jal uart1_println
                li a1, -1
                beq a0, a1, uart1_term_ret # If error, get out
                li a1, M_UART_TERM_LB
                jal uart1_println_mem_hex # Print M_UART_TERM_LB bytes
                j uart1_term_ret
uart1_term_memi: jal uart1_term_addr # Get and print the address + newline
                jal uart1_println
                li a1, -1
                beq a0, a1, uart1_term_ret # If error, get out
                li a1, M_UART_TERM_LW
                jal uart1_println_mem_2b_hex # Print M_UART_TERM_LW half-words
                j uart1_term_ret
uart1_term_memw: jal uart1_term_addr # Get and print the address + newline
                jal uart1_println
                li a1, -1
                beq a0, a1, uart1_term_ret # If error, get out
                li a1, M_UART_TERM_LW
                jal uart1_println_mem_4b_hex # Print M_UART_TERM_LW words
uart1_term_ret: m_pop_ra_a0_a1
                ret

/* Subroutine uart1_set_rx_int
   No parameter
   Set UART1 RX interrupt (RXIM) in UART1 Mask Set/Clr register UARTIMSC. */
        .global uart1_set_rx_int       # Make visible to linker (if needed)
uart1_set_rx_int: m_push_ra_a1_a2
                li a1, UART1_IMSC_S # UART1 Interrupt Mask SET (atomic)
                li a2, 1 <<  B_UART_RXIM # Mask for RX Interrupt
                sw a2, 0(a1)        # Set UART1 RX interrupt
                m_pop_ra_a1_a2
                ret

/* Subroutine uart1_clr_rx_int
   No parameter
   Clear UART1 RX interrupt (RXIM) in UART1 Mask Set/Clr register UARTIMSC. */
        .global uart1_clr_rx_int       # Make visible to linker (if needed)
uart1_clr_rx_int:  m_push_ra_a1_a2
                li a1, UART1_IMSC_C # UART1 Interrupt Mask CLR (atomic)
                li a2, 1 <<  B_UART_RXIM # Mask for RX Interrupt
                sw a2, 0(a1)        # Clear UART1 RX interrupt
                m_pop_ra_a1_a2
                ret

/* Subroutine uart1_enable_fifo
   No parameter
   Enable FIFO for UART1. */
        .global uart1_enable_fifo   # Make visible to linker (if needed)
uart1_enable_fifo:  m_push_ra_a0_a1
                li a0, UART1_LCR_H_S
                li a1, 1 << B_UART_LCR_H_FEN
                sw a1, 0(a0)
                m_pop_ra_a0_a1
                ret

/* Subroutine uart1_disable_fifo
   No parameter
   Disable FIFO for UART1. */
        .global uart1_disable_fifo   # Make visible to linker (if needed)
uart1_disable_fifo:  m_push_ra_a0_a1
                li a0, UART1_LCR_H_C
                li a1, 1 << B_UART_LCR_H_FEN
                sw a1, 0(a0)
                m_pop_ra_a0_a1
                ret

/*------ Helper functions-----------------------------------------------------------*/

/* Subroutine nibble_2_ascii_hex
   Parameter a0 = Nibble (one digit)
   Helper function to calculate ASCII hex digit from nibble (4 bit)
   From 0-9 we need to add 0x30 to get '0'-'9' and if >9 we add 0x37 to get 'a'-'f' */
#        .global nibble_2_ascii_hex
#nibble_2_ascii_hex: m_push_ra_a1
#                li a1,9
#                bgt a0, a1, n2ah_letter
#                addi a0, a0, 0x30
#                j n2ah_ret
#n2ah_letter:    addi a0, a0, 0x57
#n2ah_ret:       m_pop_ra_a1
#                ret

/* Subroutine nibble_2_ascii_hex
   Parameter a0 = Nibble (one digit)
   Helper function to calculate an ASCII hex digit from a nibble (4 bit) using a
   lookup table (LUT). */
        .global nibble_2_ascii_hex
nibble_2_ascii_hex: m_push_ra_a1
                la a1, lut_nibble_2_ascii_hex
                add a1, a1, a0      # create pointer
                lbu a0, 0(a1)
                m_pop_ra_a1
                ret

/* Subroutine asciihex_2_dec
   Parameter a0: ASCII character
   Return value a0: Decimal number
   Check if an ASCII character is a hex digit. If this is the case it
   converts ASCII to decimal. If not it displays a help text and returns -1. */
        .global asciihex_2_dec
asciihex_2_dec: m_push_ra_a1
                li a1, '0'          # Error if less than '0'
                blt a0, a1, ah2d_err
                li a1, 'f'          # Error if greater than 'f'
                bgt a0, a1, ah2d_err
                li a1, '9'          # Less or equal '9' is ok
                ble a0, a1, ah2d_conv1
                li a1, 'a'          # Bigger or equal 'a' is ok
                bge a0, a1, ah2d_conv2
ah2d_err:       la a0, text_error   # Print error text
                jal uart1_print_string
                la a0, text_help    # Print help text
                jal uart1_print_string
                li a0, -1           # Return -1 (means error)
                j ah2d_ret
ah2d_conv1:     andi a0, a0, 0x00F  # Ascii '0'-'9' (0x30-0x39) mask digit
                j ah2d_ret
ah2d_conv2:     addi a0,a0, -87     # Ascii 'a'-'f' (97-102) to dez (-87)
ah2d_ret:       m_pop_ra_a1
                ret

/* Subroutine uart0_term_addr
   Parameter a0 = Ascii character from keyboard
   Return value a0 =  32 bit address or -1 if error
   Helper for the pico2terminal program
   Echo a command, print an underscore, the address returned from uart0_read_ascii_word
   subroutine and a colon and a space to the UART. */
        .global uart0_term_addr
uart0_term_addr: m_push_ra
                jal uart0_write_byte # Echo the command
                li a0, '_'          # Print underscore
                jal uart0_write_byte
                jal uart0_read_ascii_word
                li a1, -1
                beq a0, a1, uart0_tad_ret # Error, get out, return -1
                mv a1, a0
                li a0, ':'          # Print colon
                jal uart0_write_byte
                li a0, ' '          # Print space
                jal uart0_write_byte
                mv a0, a1
uart0_tad_ret:  m_pop_ra
                ret

/* Subroutine uart1_term_addr
   Parameter a0: Ascii character from keyboard
   Return value a0: 32 bit address or -1 if error
   Helper for the Pico2Terminal program
   Echo a command, print an underscore, the address returned from uart1_read_ascii_word
   subroutine and a colon and a space to the UART. */
        .global uart1_term_addr
uart1_term_addr: m_push_ra
                jal uart1_write_byte # Echo the command
                li a0, '_'          # Print underscore
                jal uart1_write_byte
                jal uart1_read_ascii_word
                li a1, -1
                beq a0, a1, uart1_tad_ret # Error, get out, return -1
                mv a1, a0
                li a0, ':'          # Print colon
                jal uart1_write_byte
                li a0, ' '          # Print space
                jal uart1_write_byte
                mv a0, a1
uart1_tad_ret:  m_pop_ra
                ret



/* Subroutine uart1_print_meiea
   No parameter
   Print content of MEIEA (enable array 48 bit) */
        .global uart1_print_meiea # Make visible to linker (if needed)
uart1_print_meiea: m_push_ra_a0
                la a0, text_meiea
                jal uart1_print_string
                csrrsi a0, MEIEA, 0x2
                srli a0, a0, 16
                jal uart1_print_2byte_hex
                jal uart1_printus
                csrrsi a0, MEIEA, 0x1
                srli a0, a0, 16
                jal uart1_print_2byte_hex
                jal uart1_printus
                csrrsi a0, MEIEA, 0x0
                srli a0, a0, 16
                jal uart1_print_2byte_hex
                jal uart1_printsp
                m_pop_ra_a0
                ret

/* Subroutine uart1_print_meipa
   No parameter
   Print content of MEIPA (pending array 48 bit) */
        .global uart1_print_meipa # Make visible to linker (if needed)
uart1_print_meipa: m_push_ra_a0
                la a0, text_meipa
                jal uart1_print_string
                csrrsi a0, MEIPA, 0x2
                srli a0, a0, 16
                jal uart1_print_2byte_hex
                jal uart1_printus
                csrrsi a0, MEIPA, 0x1
                srli a0, a0, 16
                jal uart1_print_2byte_hex
                jal uart1_printus
                csrrsi a0, MEIPA, 0x0
                srli a0, a0, 16
                jal uart1_print_2byte_hex
                jal uart1_printsp
                m_pop_ra_a0
                ret

/* Subroutine uart1_print_meipra
   No parameter
   Print content of MEIPRA (Priority array 48 * 4 bit) */
        .global uart1_print_meipra # Make visible to linker (if needed)
uart1_print_meipra: m_push_ra_a0
                la a0, text_meipra
                jal uart1_print_string
                csrrsi a0, MEIPRA, 0xB
                srli a0, a0, 16
                jal uart1_print_2byte_hex
                jal uart1_printus
                csrrsi a0, MEIPRA, 0xA
                srli a0, a0, 16
                jal uart1_print_2byte_hex
                jal uart1_printus
                csrrsi a0, MEIPRA, 0x9
                srli a0, a0, 16
                jal uart1_print_2byte_hex
                jal uart1_printus
                csrrsi a0, MEIPRA, 0x8
                srli a0, a0, 16
                jal uart1_print_2byte_hex
                jal uart1_printus
                csrrsi a0, MEIPRA, 0x7
                srli a0, a0, 16
                jal uart1_print_2byte_hex
                jal uart1_printus
                csrrsi a0, MEIPRA, 0x6
                srli a0, a0, 16
                jal uart1_print_2byte_hex
                jal uart1_printus
                csrrsi a0, MEIPRA, 0x5
                srli a0, a0, 16
                jal uart1_print_2byte_hex
                jal uart1_printus
                csrrsi a0, MEIPRA, 0x4
                srli a0, a0, 16
                jal uart1_print_2byte_hex
                jal uart1_printus
                csrrsi a0, MEIPRA, 0x3
                srli a0, a0, 16
                jal uart1_print_2byte_hex
                jal uart1_printus
                csrrsi a0, MEIPRA, 0x2
                srli a0, a0, 16
                jal uart1_print_2byte_hex
                jal uart1_printus
                csrrsi a0, MEIPRA, 0x1
                srli a0, a0, 16
                jal uart1_print_2byte_hex
                jal uart1_printus
                csrrsi a0, MEIPRA, 0x0
                srli a0, a0, 16
                jal uart1_print_2byte_hex
                jal uart1_printsp
                m_pop_ra_a0
                ret


/* Subroutine uart1_print_irqsum_p0_s
   No parameter
   Print content of IRQSUMMARY_PROC0_SECURE0 register */
        .global uart1_print_irqsum_p0_s # Make visible to linker (if needed)
uart1_print_irqsum_p0_s: m_push_ra_a0_a1
                la a0, text_irqsum
                jal uart1_print_string
                li a1, IRQSUM_P0_S0
                lw a0, 0(a1)
                jal uart1_print_4byte_hex
                jal uart1_printsp
                m_pop_ra_a0_a1
                ret

/* Subroutine uart1_print_p0_ints
   No parameter
   Print content of 4 PROC0_INTS register (status of 32*4 GPIO interrupts) */
        .global uart1_print_p0_ints # Make visible to linker (if needed)
uart1_print_p0_ints: m_push_ra_a0_a1
                la a0, text_irqstatus
                jal uart1_print_string
                li a1, PROC0_INTS0
                lw a0, 0(a1)
                jal uart1_print_4byte_hex
                jal uart1_printsp
                lw a0, 4(a1)
                jal uart1_print_4byte_hex
                jal uart1_printsp
                lw a0, 8(a1)
                jal uart1_print_4byte_hex
                jal uart1_printsp
                lw a0, 12(a1)
                jal uart1_print_4byte_hex
                jal uart1_printsp
                m_pop_ra_a0_a1
                ret

/* Subroutine uart1_println_resets
   No parameter
   Print RESET_DONE register */
        .global uart1_println_resets # Make visible to linker (if needed)
uart1_println_resets: m_push_ra_a0_a1
                li a1, RESET_DONE
                lw a0, 0(a1)
                jal uart1_println_4byte_hex
                m_pop_ra_a0_a1
                ret

#ifdef MEM_MAP
/* Subroutine uart1_println_memory_map
   No parameter
   Print memory map with labels from linker script
   ! Comment this subroutine if you use the minimal linker script! */
        .global uart1_println_memory_map # Make visible to linker (if needed)
uart1_println_memory_map: m_push_ra_a0_a1
                la a0, text_section_start
                jal uart1_print_string
                la a0, __text_start
                jal uart1_print_4byte_hex
                la a0, section_end
                jal uart1_print_string
                la a0, __text_end
                jal uart1_println_4byte_hex
                la a0, rodata_section_start
                jal uart1_print_string
                la a0, __rodata_start
                jal uart1_print_4byte_hex
                la a0, section_end
                jal uart1_print_string
                la a0, __rodata_end
                jal uart1_println_4byte_hex
                la a0, data_section_start
                jal uart1_print_string
                la a0, __data_start
                jal uart1_print_4byte_hex
                la a0, section_end
                jal uart1_print_string
                la a0, __data_end
                jal uart1_println_4byte_hex
                la a0, bss_section_start
                jal uart1_print_string
                la a0, __bss_start
                jal uart1_print_4byte_hex
                la a0, section_end
                jal uart1_print_string
                la a0, __bss_end
                jal uart1_println_4byte_hex
                la a0, stack_hard0_top
                jal uart1_print_string
                la a0, __stack_top
                jal uart1_print_4byte_hex
                la a0, stack_bottom
                jal uart1_print_string
                la a0, __stack_bottom
                jal uart1_println_4byte_hex
                la a0, stack_hard1_top
                jal uart1_print_string
                la a0, __stack1_top
                jal uart1_print_4byte_hex
                la a0, stack_bottom
                jal uart1_print_string
                la a0, __stack1_bottom
                jal uart1_println_4byte_hex
                la a0, heap_start
                jal uart1_print_string
                la a0, __heap_start
                jal uart1_print_4byte_hex
                la a0, heap_end
                jal uart1_print_string
                la a0, __heap_end
                jal uart1_println_4byte_hex
                m_pop_ra_a0
                ret
#endif /*MEM_MAP*/

        .section .rodata.uarts, "a" # "a" means Allocatable (Read-Only)
        .balign 4
lut_nibble_2_ascii_hex:
        .ascii   "0123456789abcdef"
        .balign 4
text_error:
        .asciz   "\nERROR\nTry again!\n"
        .balign 4
text_help:
        .asciz   "\nHELP MENU\n\n" \
                 "Register value:   type 'r'+address(8digit)      e.g. r40078024\n" \
                 "Memory byte:      type 'm'+startaddress(8digit) e.g. m20000000\n" \
                 "Memory half-word: type 'i'+startaddress(8digit) e.g. i20000000\n" \
                 "Memory word (4b): type 'w'+startaddress(8digit) e.g. w20000000\n" \
                 "\n"
text_meiea:
        .asciz   "MEIEA: "
text_meipa:
        .asciz   "MEIPA: "
text_meipra:
        .asciz   "MEIPRA: "
text_irqsum:
        .asciz   "IRQSUM: "
text_irqstatus:
        .asciz   "IRQSTATUS: "
text_section_start:
        .asciz   "Text section\tstart:  \t"
rodata_section_start:
        .asciz   "Rodata section\tstart:\t"
data_section_start:
        .asciz   "Data section\tstart:  \t"
bss_section_start:
        .asciz   "Bss section\tstart:   \t"
stack_hard0_top:
        .asciz   "Stack hard0\ttop:     \t"
stack_hard1_top:
        .asciz   "Stack hard1\ttop:     \t"
heap_start:
        .asciz   "Heap          \tstart:\t"
section_end:
        .asciz   ", \tend:\t"
stack_bottom:
        .asciz   ", \tbottom:\t"
heap_end:
        .asciz   ", \tend:\t"

        .section .txt              # Switch back to text, always do this to avoid errors!
        .balign 4

