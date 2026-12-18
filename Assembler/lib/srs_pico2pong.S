### srs_pico2pong.S
### weigu.lu
### Here we collect subroutines for pico2pong
###
### Player 0 uses the left paddle
### Player 1 uses the right paddle
###
### BALL_X, BALL_Y are the centerpoint of the ball circle
### PADDLE_RY, PADDLE_LY are the top left point of the paddle
###
### init_pico2pong           - Initialize variables and send values to HDMI monitor
### read_buttons             - Read both paddle push-buttons (OR function)
### read_paddles             - Read ADCs, trim and and map and save in global vars
### trim_map_pot             - Trim the vertical range and map it to PADDLE_MY
### calc_ball_pos            - Calculate new ball position by adding velocity
### handle_wall_col          - Handle top/bottom wall collision (reverse velocity)
### handle_paddle_col        - Handle paddle collision (reverse velocity)
### handle_score             - Handle scoring
### set_ball_vel             - Set new ball velocity values from lookup table
### increase_speed           - Increase speed of the game after some time
### data_2_hdmi              - Send game data to HDMI monitor over serial
###
### MEMORY (words/bytes)
### - pico2pong_ball_vel (8/32)

#include "rp2350_definitions.S"

#define BALL_X    s7
#define BALL_Y    s8
#define BALL_VX   s9
#define BALL_VY   s10
#define BALL_RAD  s11
#define PADDLE_LY t0
#define PADDLE_RY t1
#define PADDLE_H  t2
#define PADDLE_W  t3
#define SCORE_P0  t4
#define SCORE_P1  t5
#define FLAG_PLAY t6
#define MICROS_2  a7
#define R_SPEED   a6

        ### GPIO Pins used
        .equ PIN_PB0,                14 # Push-Button 1 (digital 1 in)
        .equ PIN_PB1,                17 # Push-Button 2 (digital 2 in)
        .equ PIN_ADC0,               26 # Potentiometer 1 (analog in)
        .equ PIN_ADC1,               27 # Potentiometer 2 (analog in)
        .equ PIN_AUDIO,              10 # Output pin for Audio

        ### Pong
        .equ DISP_HEIGHT,           384
        .equ DISP_WIDTH,            512
        .equ BALL_IPOS_X,  DISP_WIDTH/2 # Initial ball pos. (middle of screen)
        .equ BALL_IPOS_Y, DISP_HEIGHT/2
        .equ BALL_IVEL_X,            -4 # Initial ball velocity in pixels per frame
        .equ BALL_IVEL_Y,             6
        .equ BALL_IRAD,               5 # Initial ball radius
        .equ PADDLE_IH,              84 # Initial height of the paddle
        .equ PADDLE_IW,              10 # Initial width of the paddle
        .equ END_SCORE,               5 # End the game if player has end score
        .equ INIT_R_SPEED_US,     22000 # Mainloop delay in us, faster if low
        .equ SPEED_UP_US,      30000000 # After this time in us the speed is increased
        .equ SPEED_UP_PERCENT,       20 # By about SPEED_UP_PERCENT
        ### Pong Sound
        .equ NOTE_LENGTH_US,      50000 # Length (us) of sound hitting wall or paddle
        .equ SONG_SPEED_BPM,        180 # "Game_Over" Song speed in bps
        .equ NOTE_WALL_HIT,          58 # MIDI note if wall hit Bb3
        .equ NOTE_PAD_HIT,           70 # MIDI note if paddle hit Bb4
        .equ NOTE_PAD_MISS,          34 # MIDI note if paddle missed Bb
        .equ NOTE_START,             84 # Starting note (C6) when button pressed
        .equ NOTE_LEN_START_US,  100000 # Time of starting note

        .section .text              # Code section
        .balign 4

/* Subroutine init_pico2pong
   No parameter
   Initialize variables and send values to HDMI monitor. */
        .global init_pico2pong
init_pico2pong: m_push_ra_a0
                li BALL_X, BALL_IPOS_X # Init variables
                li BALL_Y, BALL_IPOS_Y
                li BALL_VX, BALL_IVEL_X
                li BALL_VY, BALL_IVEL_Y
                li BALL_RAD, BALL_IRAD
                li PADDLE_H, PADDLE_IH
                li PADDLE_W, PADDLE_IW
                li R_SPEED, INIT_R_SPEED_US
                mv SCORE_P0, zero
                mv SCORE_P1, zero
                mv FLAG_PLAY, zero  # Clear flags
                mv FLAG_PLAY_SONG, zero
                li a0, PIN_PB0      # Setup PIN_PB0 as input with PU
                li a1, PULLUP
                jal init_gpio_in
                li a0, PIN_PB1      # Setup PIN_PB1 as input with PU
                li a1, PULLUP
                jal init_gpio_in
                li a0, PIN_AUDIO    # Set GPIO for sound
                li a1, 255          # Top value (same as Pot values 0-4095)
                li a2, 0            # Compare value
                jal init_pwm        # Init PWM
                li a0, PIN_ADC0     # Setup PIN_ADC1 as analog input
                jal init_gpio_adc
                li a0, PIN_ADC1     # Setup PIN_ADC1 as analog input
                jal init_gpio_adc
                jal read_paddles    # Read the paddles and send position to the monitor
                jal data_2_hdmi
                m_pop_ra_a0
                ret

/* Subroutine read_buttons
   Return value a0 = Button value (0 = pressed, 1 = no button pressed)
   Read both paddle push-buttons (OR function). */
        .global read_buttons
read_buttons:   m_push_ra
                li a0, PIN_PB0
                jal gpio_in_read
                beqz a0, read_b_ret
                li a0, PIN_PB1
                jal gpio_in_read
                beqz a0, read_b_ret
                li a0, 1
read_b_ret:     m_pop_ra
                ret

/* Subroutine read_paddles
   No parameter
   Read ADCs, trim and and map to sensible value and save in global variables. */
        .global read_paddles
read_paddles:   m_push_ra_a0
                li a0, PIN_ADC0
                jal adc_select_input
                jal adc_read_once
                jal trim_map_pot
                mv PADDLE_LY, a0
                li a0, PIN_ADC1
                jal adc_select_input
                jal adc_read_once
                jal trim_map_pot
                mv PADDLE_RY, a0
read_p_ret:     m_pop_ra_a0
                ret

/* Subroutine trim_map_pot
   Parameter a0 = Raw value from pot (0-4095)
   Return parameter a0 = Trimmed and mapped value
   Trim the vertical range and map it to DISP_HEIGHT-PADDLE_H for a better.
   use of the potentiometer range. We use a range from 2048-2*(DISP_HEIGHT-PADDLE_H)
   to 2048+2*(DISP_HEIGHT-PADDLE_H) of the pot raw value and divide by 4 to get the
   position of the paddle. */
        .global trim_map_pot
trim_map_pot:   m_push_ra_a1___a3
                li a1, DISP_HEIGHT
                sub a1, a1, PADDLE_H # DISP_HEIGHT-PADDLE_H = range of paddles in Y
                slli a1 ,a1, 1      # Multiply by 2 (e.g. 2*300 = 600)
                li a2, 2048
                add a3, a2, a1      # Potentiometer max (e.g. 2000+2*300 = 2600)
                bgt a0, a3, trim_mp_max # Greater than max, so trim to max range
                sub a3, a2, a1      # Potentiometer min (e.g. 2000-2*300 = 1400)
                blt a0, a3, trim_mp_min # Less than min, so trim to zero
                sub a0, a0, a3      # Pot value = pot value - min (map)
                srli a0, a0, 2      # Divide by 4
                j trim_mp_ret
trim_mp_min:    mv a0, zero
                j trim_mp_ret
trim_mp_max:    mv a0, a1
trim_mp_ret:    m_pop_ra_a1___a3
                ret

/* Subroutine calc_ball_pos
   No parameter
   Calculate new ball position by adding velocity. */
        .global calc_ball_pos
calc_ball_pos:  add BALL_X, BALL_X, BALL_VX
                add BALL_Y, BALL_Y, BALL_VY
                ret

/* Subroutine handle_wall_col
   Return parameter a0 = Sound (0 no sound, MIDI note for sound)
   Return parameter a1 = Length of the note to play in microseconds
   Handle top/bottom wall collision (reverse velocity). */
        .global handle_wall_col
handle_wall_col: m_push_ra_a2
                sub a1, BALL_Y, BALL_RAD # If (BALL_Y - BALL_RAD) <= 0:  Top wall hit
                blez a1, handle_wc_hitt
                add a1, BALL_Y, BALL_RAD # Elif (ball_y+ball_r)>=height: Bott wall hit
                li a2, DISP_HEIGHT
                bge a1, a2, handle_wc_hitb
                mv a0, zero
                mv a1, zero
                j handle_wc_ret
handle_wc_hitt: mv BALL_Y, BALL_RAD # BALL_Y =  BALL_RAD
                j handle_wc_hit
handle_wc_hitb: sub BALL_Y, a2, BALL_RAD # BALL_Y =  DISP_HEIGHT - BALL_RAD
handle_wc_hit:  neg BALL_VY, BALL_VY # BOUNCE (reverse vertical velocity)
                li a0, NOTE_WALL_HIT
                li a1, NOTE_LENGTH_US # Midi note returned in a0 (srs_pico2pong.S)
                li NOTE_VELOCITY, 127 # Set sound velocity to max.
handle_wc_ret:  m_pop_ra_a2
                ret

/* Subroutine handle_paddle_col
   Return parameter a0 = Sound (0 no sound, MIDI note for sound)
   Return parameter  a1 = Length of the note to play in microseconds
   # Handle paddle collision (reverse velocity). */
        .global handle_paddle_col
handle_paddle_col: m_push_ra_a2_a3
                # Left paddle collision
                sub a2, BALL_X, BALL_RAD # X: BALL_X - BALL_RAD
                addi a3, PADDLE_W, 1 # BALL_X - BALL_RAD < paddle left border + 1
                slt a0, a2, a3      # Set a0 = 1 if less (1 condition given)
                addi a3, BALL_Y, 1  # Y: PADDLE_LY < BALL_Y + 1
                slt a1, PADDLE_LY, a3 # a1 = 1 if ball above paddle bottom (2 cond.)
                add a0, a0, a1      # Sum up flags up to a0
                add a3, PADDLE_LY, PADDLE_H # BALL_Y < PADDLE_LY + PADDLE_H + 1
                addi a3, a3, 1
                slt a1, BALL_Y, a3  # Set a1 = 1 if ball under paddle top (3 cond.)
                add a0, a0, a1      # Sum up flags up to a0
                li a1, 3            # All 3 conditions are true, so we've got a hit
                beq a0, a1, handle_pc_hitl
                # Right paddle collision
                add a3, BALL_X, BALL_RAD # X: BALL_X + BALL_R
                li a2, DISP_WIDTH   # Paddle_right_x = DISP_WIDTH - PADDLE_W
                sub a2, a2, PADDLE_W #
                addi a2, a2, -1     # Paddle_right_x -1 < BALL_X + BALL_R
                slt a0, a2, a3      # Set a1 = 1 if less  (1 condition given)
                addi a3, BALL_Y, 1  # Y: PADDLE_RY < BALL_Y + 1
                slt a1, PADDLE_RY, a3 # Set a4 = 1 if ball above paddle
                add a0, a0, a1      # Sum flags up to a0
                add a3, PADDLE_RY, PADDLE_H # BALL_Y < PADDLE_RY + PADDLE_H + 1
                addi a3, a3, 1
                slt a1, BALL_Y, a3  # Set a4 = 1 if ball under paddle
                add a0, a0, a1      # Sum up flags up to a0
                li a1, 3            # All 3 conditions are true, so we've got a hit
                beq a0, a1, handle_pc_hitr
                mv a0, zero
                mv a1, zero
                j handle_pc_ret
handle_pc_hitl: add BALL_X, PADDLE_W, BALL_RAD # BALL_X = 0 + PADDLE_W + BALL_RAD
                j handle_pc_hit
handle_pc_hitr: li a2, DISP_WIDTH   # Paddle_right_x = DISP_WIDTH - PADDLE_W
                sub a2, a2, PADDLE_W
                sub BALL_X, a2, BALL_RAD # BALL_X = DISP_WIDTH - PADDLE_W - BALL_RAD
handle_pc_hit:  neg BALL_VX, BALL_VX # BOUNCE (reverse horizontal velocity)
                li a0, NOTE_PAD_HIT
                li a1, NOTE_LENGTH_US # Midi note returned in a0 (srs_pico2pong.S)
                li NOTE_VELOCITY, 127 # Set sound velocity to max.
handle_pc_ret:  m_pop_ra_a2_a3
                ret

/* Subroutine handle_score
   Return parameter a0 = Sound (0 no sound, MIDI note for sound)
   Return parameter a1 = Length of the note to play in microseconds
   # Handle scoring, scoring sound and and game over. */
        .global handle_score
handle_score:   m_push_ra_a2
                sub a1, BALL_X, BALL_RAD # If (BALL_X - BALL_RAD) <= 0:
                blez a1, handle_s_l_hit  # To left wall hit
                add a1, BALL_X, BALL_RAD # Elif (BALL_X + BALL_RAD) >= DISP_WIDTH
                li a2, DISP_WIDTH
                bge a1, a2, handle_s_r_hit # To right wall hit
                mv a0, zero         # Get out
                mv a1, zero
                j handle_s_ret
handle_s_l_hit: add SCORE_P1, SCORE_P1, 1 # Left hit, increment score right player
                j handle_s_check
handle_s_r_hit: add SCORE_P0, SCORE_P0, 1 # Right hit increment score left player
handle_s_check: li a1, END_SCORE    # Check if game over
                beq SCORE_P0, a1, handle_s_stop
                beq SCORE_P1, a1, handle_s_stop
                li a0, NOTE_PAD_MISS # If not play a sad MIDI note
                li a1, NOTE_LENGTH_US # Midi note returned in a0 (srs_pico2pong.S)
                li NOTE_VELOCITY, 127 # Set sound velocity to max.
                j handle_s_ballr
handle_s_stop:  mv FLAG_PLAY, zero  # Stop the game (game over)
                li FLAG_PLAY_SONG, 1
handle_s_ballr: li BALL_X, BALL_IPOS_X # Reset ball position to screen midst
                li BALL_Y, BALL_IPOS_Y
                jal data_2_hdmi     # To be fast enough
                jal set_ball_vel    # Change ball velocity to random value
handle_s_ret:   m_pop_ra_a2
                ret

/* Subroutine set_ball_vel
   No parameter
   Change ball velocity to a random value by using microseconds time and a lookup
   table. */
           .global set_ball_vel
set_ball_vel:   m_push_ra_a0_a1
                jal micros_32       # Pseudo randomness with micros_32
                li a1, 0x0000000F   # Mask 4 bit = 16 possibilities (0-15)
                and a0, a0, a1
                slli a0, a0, 1      # Multiply by 2 (x,y pairs)
                la a1, pico2pong_ball_vel
                add a1, a1, a0      # Calculate address (pointer)
                lb BALL_VX, 0(a1)   # Load vx
                lb BALL_VY, 1(a1)   # Load vy (offset 1)
                m_pop_ra_a0_a1
                ret

/* Subroutine increase_speed
   No parameter
   Increase speed with SPEED_UP_PERCENT (e.g. 20%) every SPEED_UP_US (e.g. 30s).
   We use a global variable MICROS_2 to save the next increase time.
   This variable must be initialized in main! */
        .global increase_speed
increase_speed: m_push_ra_a0___a3
                jal micros_32       # Get micros
                ble a0, MICROS_2, increase_s_ret # If less than MICROS_2, get out
                li a2, SPEED_UP_PERCENT
                mul a3, R_SPEED, a2 # R_SPEED * SPEED_UP_PERCENT
                li a2, 100
                div a3, a3, a2      # R_SPEED * SPEED_UP_PERCENT / 100
                sub R_SPEED, R_SPEED, a3 # Reduce R_SPEED: R_speed-R_speed*PERC./100
                li a2, SPEED_UP_US
                add MICROS_2, MICROS_2, a2 # Calculate new speed up time (to MICROS_2)
increase_s_ret: m_pop_ra_a0___a3
                ret

/* Subroutine data_2_hdmi
   No parameter
   Send game data to HDMI monitor over serial. */
        .global data_2_hdmi
data_2_hdmi:    m_push_ra_a0
                li a0, 0xEE         # Header
                jal uart1_write_byte
                li a0, 'p'          # Left paddle = paddle 0
                jal uart1_write_byte
                mv a0, PADDLE_LY
                jal uart1_print_byte
                li a0, 'q'          # Right paddle = paddle 1
                jal uart1_write_byte
                mv a0, PADDLE_RY
                jal uart1_print_byte
                li a0, 'x'          # X ball position
                jal uart1_write_byte
                mv a0, BALL_X
                jal uart1_print_byte
                li a0, 'y'          # Y ball position
                jal uart1_write_byte
                mv a0, BALL_Y
                jal uart1_print_byte
                li a0, 's'          # Score player 0
                jal uart1_write_byte
                mv a0, SCORE_P0
                jal uart1_print_byte
                li a0, 't'          # Score player 1
                jal uart1_write_byte
                mv a0, SCORE_P1
                jal uart1_print_byte
                li a0, '\n'         # End of line
                jal uart1_write_byte
                m_pop_ra_a0
                ret


        .section .rodata.pico2pong, "a" # "a" means Allocatable (Read-Only)
        .balign 4
        .global pico2pong_ball_vel
pico2pong_ball_vel:
        .byte   -4,  6, -4, -6, -4,  7, -4, -7,  4,  6,  4, -6,  4,  7,  4, -7
        .byte   -5,  6, -5, -6, -5,  7, -5, -7,  5,  6,  5, -6,  5,  7,  5, -7

        .section .txt              # Switch back to text, always do this to avoid errors!
        .balign 4

