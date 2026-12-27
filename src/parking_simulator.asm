# ==============================================================================
# Project : 8-Slot Smart Parking Simulator in MIPS Assembly
# Target  : MARS MIPS Simulator (standard syscalls 1, 4, 8, 10, 11)
# Storage : Single byte (parking_byte @ 0x10010000), 1 bit per slot
# Mapping : Bit 0 (LSB / rightmost) = Slot 1  ...  Bit 7 (MSB / leftmost) = Slot 8
#           0 = FREE, 1 = OCCUPIED
#
# Group Members & Roles (Form A):
#   - Noor Mustafa  (f2025376314) : Menu, safe input parser, range validation
#   - Umamah Khalil (f2025376349) : Bit-mask, park, remove, and reset logic
#   - Faiqa Jabbar  (f2025376350) : Status display, byte-in-memory view, tests
# ==============================================================================

.data
    # --------------------------------------------------------------------------
    # SINGLE-BYTE PARKING STORAGE (placed first in .data -> 0x10010000 in MARS)
    # --------------------------------------------------------------------------
    parking_byte:   .byte 0x00
    .align 2                        # Zero-pad 3 bytes so strings start at a
                                    # word boundary; keeps 0x10010000 readable
                                    # as 0x000000XX in MARS Data Segment view.
                                    # Code ONLY reads/writes 1 byte via lbu/sb.

    # Menu & general UI messages
    header_line:    .asciiz "\n========================================\n"
    title_msg:      .asciiz "  8-SLOT SMART PARKING SIMULATOR (MIPS)\n"
    divider_line:   .asciiz "----------------------------------------\n"
    menu_msg:       .asciiz "\nMenu:\n  1. Park a Car\n  2. Remove a Car\n  3. View Parking Status\n  4. Reset All Slots\n  5. Exit\nEnter choice (1-5): "
    invalid_menu:   .asciiz "\n[ERROR] Invalid menu choice. Please enter a number from 1 to 5.\n"
    invalid_num:    .asciiz "\n[ERROR] Invalid input. Please enter digits only.\n"

    # Slot prompt & validation messages
    prompt_park:    .asciiz "Enter slot number to PARK (1-8): "
    prompt_remove:  .asciiz "Enter slot number to REMOVE (1-8): "
    err_slot_range: .asciiz "\n[ERROR] Invalid slot number! Please enter a value from 1 to 8.\n"

    # Park / Remove / Reset feedback messages
    msg_park_ok_1:  .asciiz "\n[OK] Car parked successfully in Slot "
    msg_park_occ_1: .asciiz "\n[OCCUPIED] Slot "
    msg_park_occ_2: .asciiz " is already occupied! No changes made.\n"

    msg_rem_ok_1:   .asciiz "\n[OK] Car removed successfully from Slot "
    msg_rem_emp_1:  .asciiz "\n[EMPTY] Slot "
    msg_rem_emp_2:  .asciiz " is already free! No changes made.\n"

    msg_reset_ok:   .asciiz "\n[OK] All 8 parking slots have been cleared.\n"
    msg_period_nl:  .asciiz ".\n"
    msg_exit:       .asciiz "\nExiting Smart Parking Simulator. Goodbye!\n"

    # Status display messages
    status_title:   .asciiz "\n--- PARKING LOT STATUS ---\n"
    msg_slot_lbl:   .asciiz "  Slot "
    msg_bit_lbl_1:  .asciiz " (bit "
    msg_bit_lbl_2:  .asciiz "): "
    msg_free:       .asciiz "[FREE]\n"
    msg_occupied:   .asciiz "[OCCUPIED]\n"
    msg_summary_1:  .asciiz "Occupied: "
    msg_summary_2:  .asciiz " / 8  |  Free: "
    msg_nl:         .asciiz "\n"

    # Visual bit-strip (both lines align columns starting at index 16)
    msg_map_hdr:    .asciiz "Slots  (8->1):  8 7 6 5 4 3 2 1\n"
    msg_bits_hdr:   .asciiz "Bits   (7->0):  "
    msg_space:      .asciiz " "

    # Byte-in-memory inspection labels
    msg_mem_addr:   .asciiz "Memory Address : 0x"
    msg_byte_bin:   .asciiz "Parking Byte   : "
    msg_bin_suffix: .asciiz " (binary)\n"
    msg_byte_hex:   .asciiz "Hex / Unsigned : 0x"
    msg_dec_sep:    .asciiz "  (decimal: "
    msg_dec_end:    .asciiz ")\n"

    # Lookup table & safe input buffer
    hex_digits:     .asciiz "0123456789ABCDEF"
    input_buf:      .space 64

.text
.globl main

# ==============================================================================
# MODULE 1: MENU & INPUT VALIDATION (Noor Mustafa)
# ==============================================================================

main:
    la      $a0, header_line
    li      $v0, 4
    syscall
    la      $a0, title_msg
    li      $v0, 4
    syscall
    la      $a0, header_line
    li      $v0, 4
    syscall

menu_loop:
    la      $a0, menu_msg
    li      $v0, 4
    syscall

    jal     read_int_safe
    beq     $v0, $zero, menu_bad_input

    li      $t0, 1
    beq     $v1, $t0, do_park
    li      $t0, 2
    beq     $v1, $t0, do_remove
    li      $t0, 3
    beq     $v1, $t0, do_view
    li      $t0, 4
    beq     $v1, $t0, do_reset
    li      $t0, 5
    beq     $v1, $t0, do_exit

menu_bad_input:
    la      $a0, invalid_menu
    li      $v0, 4
    syscall
    j       menu_loop

do_park:
    jal     park_car
    j       menu_loop

do_remove:
    jal     remove_car
    j       menu_loop

do_view:
    jal     view_status
    j       menu_loop

do_reset:
    jal     reset_lot
    j       menu_loop

do_exit:
    la      $a0, msg_exit
    li      $v0, 4
    syscall
    li      $v0, 10                 # Exit cleanly
    syscall

# ------------------------------------------------------------------------------
# read_int_safe
# Reads text via syscall 8 and parses a strict signed decimal integer.
# Prevents MARS syscall 5 crashes on empty lines or letters.
# Output: $v0 = 1 if valid integer, 0 if invalid/empty/overflow
#         $v1 = parsed integer value (when $v0 == 1)
# ------------------------------------------------------------------------------
read_int_safe:
    la      $a0, input_buf
    li      $a1, 64
    li      $v0, 8                  # syscall 8: read_string
    syscall

    la      $t1, input_buf          # $t1 = buffer pointer
    li      $t0, 0                  # $t0 = accumulated magnitude
    li      $t3, 0                  # $t3 = sign flag (0 = +, 1 = -)
    li      $t4, 0                  # $t4 = count of parsed digits

ris_skip_ws:
    lbu     $t2, 0($t1)
    li      $t5, 32                 # ' '
    beq     $t2, $t5, ris_ws_next
    li      $t5, 9                  # '\t'
    beq     $t2, $t5, ris_ws_next
    j       ris_check_sign
ris_ws_next:
    addi    $t1, $t1, 1
    j       ris_skip_ws

ris_check_sign:
    li      $t5, 45                 # '-'
    beq     $t2, $t5, ris_set_neg
    li      $t5, 43                 # '+'
    beq     $t2, $t5, ris_skip_sign
    j       ris_parse_loop
ris_set_neg:
    li      $t3, 1
ris_skip_sign:
    addi    $t1, $t1, 1

ris_parse_loop:
    lbu     $t2, 0($t1)
    beq     $t2, $zero, ris_done    # null terminator
    li      $t5, 10                 # '\n'
    beq     $t2, $t5, ris_done
    li      $t5, 13                 # '\r'
    beq     $t2, $t5, ris_done
    li      $t5, 32                 # trailing ' '
    beq     $t2, $t5, ris_skip_trail
    li      $t5, 9                  # trailing '\t'
    beq     $t2, $t5, ris_skip_trail

    # Verify ASCII digit '0'..'9' (48..57)
    li      $t5, 48
    blt     $t2, $t5, ris_invalid
    li      $t5, 57
    bgt     $t2, $t5, ris_invalid

    # Guard against 32-bit signed overflow
    li      $t5, 100000000
    bgt     $t0, $t5, ris_invalid

    # acc = acc * 10 + (ch - '0')  using shifts (8x + 2x = 10x)
    sll     $t6, $t0, 3
    sll     $t7, $t0, 1
    add     $t0, $t6, $t7
    addi    $t2, $t2, -48
    add     $t0, $t0, $t2
    addi    $t4, $t4, 1
    addi    $t1, $t1, 1
    j       ris_parse_loop

ris_skip_trail:
    beq     $t4, $zero, ris_invalid
ris_trail_loop:
    addi    $t1, $t1, 1
    lbu     $t2, 0($t1)
    beq     $t2, $zero, ris_done
    li      $t5, 10                 # '\n'
    beq     $t2, $t5, ris_done
    li      $t5, 13                 # '\r'
    beq     $t2, $t5, ris_done
    li      $t5, 32                 # ' '
    beq     $t2, $t5, ris_trail_loop
    li      $t5, 9                  # '\t'
    beq     $t2, $t5, ris_trail_loop
    j       ris_invalid             # reject garbage like "3 6" or "3a"

ris_done:
    beq     $t4, $zero, ris_invalid # reject empty line or lone sign
    beq     $t3, $zero, ris_ok
    sub     $t0, $zero, $t0
ris_ok:
    li      $v0, 1
    move    $v1, $t0
    jr      $ra

ris_invalid:
    li      $v0, 0
    li      $v1, 0
    jr      $ra

# ------------------------------------------------------------------------------
# validate_slot
# Input : $a0 = slot number
# Output: $v0 = 1 if 1 <= slot <= 8, else 0
# ------------------------------------------------------------------------------
validate_slot:
    li      $t0, 1
    blt     $a0, $t0, vs_bad
    li      $t0, 8
    bgt     $a0, $t0, vs_bad
    li      $v0, 1
    jr      $ra
vs_bad:
    li      $v0, 0
    jr      $ra

# ==============================================================================
# MODULE 2: PARK, REMOVE & BIT-MASK LOGIC (Umamah Khalil)
# ==============================================================================

# ------------------------------------------------------------------------------
# compute_mask
# Maps Slot 1 -> bit 0 (rightmost / 0x01) ... Slot 8 -> bit 7 (leftmost / 0x80)
# Input : $a0 = valid slot number (1..8)
# Output: $v0 = 1 << (slot - 1)
# ------------------------------------------------------------------------------
compute_mask:
    addi    $t0, $a0, -1            # bit index = slot - 1 (0..7)
    li      $t1, 1
    sllv    $v0, $t1, $t0           # mask = 1 << bit_index
    jr      $ra

# ------------------------------------------------------------------------------
# park_car
# Sets the target slot's bit to 1 if free; warns without changing byte if full.
# ------------------------------------------------------------------------------
park_car:
    addi    $sp, $sp, -12
    sw      $ra, 8($sp)
    sw      $s0, 4($sp)             # $s0 = slot number
    sw      $s1, 0($sp)             # $s1 = bit mask

    la      $a0, prompt_park
    li      $v0, 4
    syscall

    jal     read_int_safe
    beq     $v0, $zero, pk_bad_num
    move    $s0, $v1

    move    $a0, $s0
    jal     validate_slot
    beq     $v0, $zero, pk_bad_range

    move    $a0, $s0
    jal     compute_mask
    move    $s1, $v0

    la      $t0, parking_byte
    lbu     $t1, 0($t0)             # unsigned load avoids sign-extension on bit 7

    and     $t2, $t1, $s1           # test target bit
    bne     $t2, $zero, pk_occupied

    or      $t1, $t1, $s1           # set target bit to 1
    sb      $t1, 0($t0)             # write single byte back to memory

    la      $a0, msg_park_ok_1
    li      $v0, 4
    syscall
    move    $a0, $s0
    li      $v0, 1
    syscall
    la      $a0, msg_period_nl
    li      $v0, 4
    syscall
    j       pk_show_byte

pk_occupied:
    la      $a0, msg_park_occ_1
    li      $v0, 4
    syscall
    move    $a0, $s0
    li      $v0, 1
    syscall
    la      $a0, msg_park_occ_2
    li      $v0, 4
    syscall
    j       pk_show_byte

pk_bad_range:
    la      $a0, err_slot_range
    li      $v0, 4
    syscall
    j       pk_show_byte

pk_bad_num:
    la      $a0, invalid_num
    li      $v0, 4
    syscall

pk_show_byte:
    jal     print_byte_info

    lw      $s1, 0($sp)
    lw      $s0, 4($sp)
    lw      $ra, 8($sp)
    addi    $sp, $sp, 12
    jr      $ra

# ------------------------------------------------------------------------------
# remove_car
# Clears the target slot's bit to 0 using AND with (~mask) if occupied.
# ------------------------------------------------------------------------------
remove_car:
    addi    $sp, $sp, -12
    sw      $ra, 8($sp)
    sw      $s0, 4($sp)             # $s0 = slot number
    sw      $s1, 0($sp)             # $s1 = bit mask

    la      $a0, prompt_remove
    li      $v0, 4
    syscall

    jal     read_int_safe
    beq     $v0, $zero, rm_bad_num
    move    $s0, $v1

    move    $a0, $s0
    jal     validate_slot
    beq     $v0, $zero, rm_bad_range

    move    $a0, $s0
    jal     compute_mask
    move    $s1, $v0

    la      $t0, parking_byte
    lbu     $t1, 0($t0)             # unsigned load

    and     $t2, $t1, $s1           # test target bit
    beq     $t2, $zero, rm_empty

    nor     $t3, $s1, $zero         # $t3 = ~mask
    and     $t1, $t1, $t3           # clear target bit, preserve all other 7 bits
    andi    $t1, $t1, 0xFF
    sb      $t1, 0($t0)             # write single byte back to memory

    la      $a0, msg_rem_ok_1
    li      $v0, 4
    syscall
    move    $a0, $s0
    li      $v0, 1
    syscall
    la      $a0, msg_period_nl
    li      $v0, 4
    syscall
    j       rm_show_byte

rm_empty:
    la      $a0, msg_rem_emp_1
    li      $v0, 4
    syscall
    move    $a0, $s0
    li      $v0, 1
    syscall
    la      $a0, msg_rem_emp_2
    li      $v0, 4
    syscall
    j       rm_show_byte

rm_bad_range:
    la      $a0, err_slot_range
    li      $v0, 4
    syscall
    j       rm_show_byte

rm_bad_num:
    la      $a0, invalid_num
    li      $v0, 4
    syscall

rm_show_byte:
    jal     print_byte_info

    lw      $s1, 0($sp)
    lw      $s0, 4($sp)
    lw      $ra, 8($sp)
    addi    $sp, $sp, 12
    jr      $ra

# ------------------------------------------------------------------------------
# reset_lot
# Clears all 8 bits back to 0 (convenient between instructor demo test cases).
# ------------------------------------------------------------------------------
reset_lot:
    addi    $sp, $sp, -4
    sw      $ra, 0($sp)

    la      $t0, parking_byte
    sb      $zero, 0($t0)

    la      $a0, msg_reset_ok
    li      $v0, 4
    syscall
    jal     print_byte_info

    lw      $ra, 0($sp)
    addi    $sp, $sp, 4
    jr      $ra

# ==============================================================================
# MODULE 3: STATUS DISPLAY & BYTE-IN-MEMORY INSPECTION (Faiqa Jabbar)
# ==============================================================================

# ------------------------------------------------------------------------------
# view_status
# Prints each slot (1..8) as [FREE] or [OCCUPIED], visual bit strip (8->1),
# occupied/free totals, and the byte's address, binary, hex, and decimal.
# ------------------------------------------------------------------------------
view_status:
    addi    $sp, $sp, -20
    sw      $ra, 16($sp)
    sw      $s0, 12($sp)            # $s0 = unsigned byte value
    sw      $s1, 8($sp)             # $s1 = slot counter (1..8)
    sw      $s2, 4($sp)             # $s2 = occupied count
    sw      $s3, 0($sp)             # $s3 = bit counter (7..0) for strip

    la      $t0, parking_byte
    lbu     $s0, 0($t0)
    li      $s1, 1
    li      $s2, 0

    la      $a0, status_title
    li      $v0, 4
    syscall

vs_slot_loop:
    li      $t0, 8
    bgt     $s1, $t0, vs_strip_init

    la      $a0, msg_slot_lbl
    li      $v0, 4
    syscall
    move    $a0, $s1
    li      $v0, 1
    syscall
    la      $a0, msg_bit_lbl_1
    li      $v0, 4
    syscall
    addi    $a0, $s1, -1            # bit index = slot - 1
    li      $v0, 1
    syscall
    la      $a0, msg_bit_lbl_2
    li      $v0, 4
    syscall

    move    $a0, $s1
    jal     compute_mask
    and     $t0, $s0, $v0
    bne     $t0, $zero, vs_print_occ

    la      $a0, msg_free
    li      $v0, 4
    syscall
    j       vs_slot_next

vs_print_occ:
    la      $a0, msg_occupied
    li      $v0, 4
    syscall
    addi    $s2, $s2, 1

vs_slot_next:
    addi    $s1, $s1, 1
    j       vs_slot_loop

vs_strip_init:
    la      $a0, msg_nl
    li      $v0, 4
    syscall
    la      $a0, msg_map_hdr
    li      $v0, 4
    syscall
    la      $a0, msg_bits_hdr
    li      $v0, 4
    syscall
    li      $s3, 7

vs_strip_loop:
    blt     $s3, $zero, vs_strip_done
    srlv    $t0, $s0, $s3
    andi    $t0, $t0, 1
    addi    $a0, $t0, 48            # '0' or '1'
    li      $v0, 11
    syscall
    la      $a0, msg_space
    li      $v0, 4
    syscall
    addi    $s3, $s3, -1
    j       vs_strip_loop

vs_strip_done:
    la      $a0, msg_nl
    li      $v0, 4
    syscall
    la      $a0, msg_summary_1
    li      $v0, 4
    syscall
    move    $a0, $s2                # occupied count
    li      $v0, 1
    syscall
    la      $a0, msg_summary_2
    li      $v0, 4
    syscall
    li      $t0, 8
    sub     $a0, $t0, $s2           # free count = 8 - occupied
    li      $v0, 1
    syscall
    la      $a0, msg_nl
    li      $v0, 4
    syscall
    la      $a0, divider_line
    li      $v0, 4
    syscall

    jal     print_byte_info

    lw      $s3, 0($sp)
    lw      $s2, 4($sp)
    lw      $s1, 8($sp)
    lw      $s0, 12($sp)
    lw      $ra, 16($sp)
    addi    $sp, $sp, 20
    jr      $ra

# ------------------------------------------------------------------------------
# print_byte_info
# Displays parking_byte's memory address, 8-bit binary, hex, and unsigned value.
# ------------------------------------------------------------------------------
print_byte_info:
    addi    $sp, $sp, -12
    sw      $ra, 8($sp)
    sw      $s0, 4($sp)             # $s0 = address of parking_byte
    sw      $s1, 0($sp)             # $s1 = unsigned byte value

    la      $s0, parking_byte
    lbu     $s1, 0($s0)

    la      $a0, msg_mem_addr
    li      $v0, 4
    syscall
    move    $a0, $s0
    jal     print_hex_word
    la      $a0, msg_nl
    li      $v0, 4
    syscall

    la      $a0, msg_byte_bin
    li      $v0, 4
    syscall
    move    $a0, $s1
    jal     print_bin_byte
    la      $a0, msg_bin_suffix
    li      $v0, 4
    syscall

    la      $a0, msg_byte_hex
    li      $v0, 4
    syscall
    move    $a0, $s1
    jal     print_hex_byte
    la      $a0, msg_dec_sep
    li      $v0, 4
    syscall
    move    $a0, $s1
    li      $v0, 1
    syscall
    la      $a0, msg_dec_end
    li      $v0, 4
    syscall

    lw      $s1, 0($sp)
    lw      $s0, 4($sp)
    lw      $ra, 8($sp)
    addi    $sp, $sp, 12
    jr      $ra

# ------------------------------------------------------------------------------
# print_bin_byte: prints lower 8 bits of $a0 from bit 7 down to bit 0
# ------------------------------------------------------------------------------
print_bin_byte:
    move    $t0, $a0
    li      $t1, 7
pbb_loop:
    blt     $t1, $zero, pbb_done
    srlv    $t2, $t0, $t1
    andi    $t2, $t2, 1
    addi    $a0, $t2, 48
    li      $v0, 11
    syscall
    addi    $t1, $t1, -1
    j       pbb_loop
pbb_done:
    jr      $ra

# ------------------------------------------------------------------------------
# print_hex_byte: prints lower 8 bits of $a0 as 2 uppercase hex digits
# ------------------------------------------------------------------------------
print_hex_byte:
    move    $t0, $a0
    la      $t1, hex_digits

    srl     $t2, $t0, 4
    andi    $t2, $t2, 0x0F
    add     $t3, $t1, $t2
    lbu     $a0, 0($t3)
    li      $v0, 11
    syscall

    andi    $t2, $t0, 0x0F
    add     $t3, $t1, $t2
    lbu     $a0, 0($t3)
    li      $v0, 11
    syscall
    jr      $ra

# ------------------------------------------------------------------------------
# print_hex_word: prints 32-bit value in $a0 as 8 uppercase hex digits
# ------------------------------------------------------------------------------
print_hex_word:
    move    $t0, $a0
    la      $t1, hex_digits
    li      $t2, 28
phw_loop:
    blt     $t2, $zero, phw_done
    srlv    $t3, $t0, $t2
    andi    $t3, $t3, 0x0F
    add     $t4, $t1, $t3
    lbu     $a0, 0($t4)
    li      $v0, 11
    syscall
    addi    $t2, $t2, -4
    j       phw_loop
phw_done:
    jr      $ra
