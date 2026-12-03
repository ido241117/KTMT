# ===========================================================================
# CO DAM (checkers) bang hop ngu MIPS - chay tren MARS
#
# Mang board gom 64 byte (8 hang x 8 cot), hang 0 o tren cung:
#   0 = o trong, 1/-1 = tot Den/Do, 2/-2 = vua Den/Do
#
# Quy uoc thanh ghi dung xuyen suot chuong trinh chinh:
#   $s0 = dia chi board        $s4 = luot hien tai (1 Den, -1 Do)
#   $s1 = o xuat phat (0-63)   $s6 = 1 neu nuoc vua di la nuoc an
#   $s2 = o den (0-63); luc chon quan, tam giu so o vua nhap de in loi
#                              $s7 = 1 khi dang trong chuoi an bat buoc
#   $s3 = gia tri quan dang di (1/-1 tot, 2/-2 vua)
#   $s5 = so nuoc di trong move_list cua quan dang chon
# ===========================================================================


# ###########################################################################
# PHAN 1 - LUONG CHINH: BAT DAU VAN, CHON QUAN, CHON NUOC DI
# ###########################################################################
.data
    # board = [0] * 64           (8 hang x 8 cot)
board:   .space 64
quit_message: .asciiz "Ket thuc van choi.\n"

.text
.globl main

# ===========================================================================
# def main():
#     while True:                         # moi vong lap la mot van
#         new_game()
#         while van chua ket thuc:
#             display_board()
# ===========================================================================
main:
    # board_addr = &board
    la    $s0, board

    # ---------- BUOC 1: BAT DAU VAN MOI ----------
    # initialize_board() ; turn = DEN
new_game:
    jal   initialize_board
    li    $s4, 1

    # ---------- BUOC 2: IN BAN CO VA HOI O XUAT PHAT ----------
turn_start:
    # display_board()
    jal   display_board
    # (chua co nuoc di) thoat
    j     game_exit

game_exit:
    # print("Ket thuc van choi.") ; exit()
    la    $a0, quit_message
    li    $v0, 4
    syscall
    li    $v0, 10                 # syscall 10 = exit
    syscall

# ===========================================================================
# def initialize_board():
#     """Do o ba hang tren, Den o ba hang duoi, chi dat quan tren o toi."""
# ===========================================================================
initialize_board:
    # for i in range(64):
    li    $t0, 0
initialize_loop:
    #   row = i // 8 ; col = i % 8
    srl   $t1, $t0, 3
    andi  $t2, $t0, 7
    #   if (row + col) % 2 == 0: value = 0          (o sang)
    addu  $t3, $t1, $t2
    andi  $t3, $t3, 1
    beq   $t3, $zero, initialize_empty
    #   elif row < 3: value = -1                    (tot Do)
    slti  $t3, $t1, 3
    bne   $t3, $zero, initialize_red
    #   elif row < 5: value = 0                     (hai hang giua trong)
    slti  $t3, $t1, 5
    bne   $t3, $zero, initialize_empty
    #   else: value = 1                             (tot Den)
    li    $t3, 1
    j     initialize_store
initialize_red:
    li    $t3, -1
    j     initialize_store
initialize_empty:
    move  $t3, $zero
initialize_store:
    #   board[i] = value
    addu  $t4, $s0, $t0
    sb    $t3, 0($t4)
    addiu $t0, $t0, 1
    slti  $t3, $t0, 64
    bne   $t3, $zero, initialize_loop
    # return
    jr    $ra





# ###########################################################################
# PHAN 3 - GIAO DIEN VA TRUONG HOP DAC BIET
#   het van / hoa / choi lai, thong bao loi, in ban co, doc input,
#   in danh sach nuoc di, dong trang thai duoi ban co
# ###########################################################################
.data
    # Cac chuoi dung de in ban co
newline: .asciiz "\n"
board_border: .asciiz "+------+------+------+------+------+------+------+------+\n"
cell_left: .asciiz "| "
light_cell: .asciiz "     "
row_end: .asciiz "|\n"

.text



# ===========================================================================
# def display_board():
#     """In ban co dang luoi; moi o toi hien ky hieu quan va so o 1-32."""
# ===========================================================================
display_board:
    # print()
    la    $a0, newline
    li    $v0, 4
    syscall
    # print(board_border)
    la    $a0, board_border
    syscall

    # for r in range(8):
    li    $t0, 0
print_row:
    #   for c in range(8):
    li    $t1, 0
print_column:
    #     print("| ", end="")
    la    $a0, cell_left
    li    $v0, 4
    syscall
    #     if (r + c) % 2 == 0: in o sang
    addu  $t2, $t0, $t1
    andi  $t2, $t2, 1
    beq   $t2, $zero, print_light

    #     i = r * 8 + c
    sll   $t7, $t0, 3
    addu  $t7, $t7, $t1
    #     piece = board[i]
    addu  $t2, $s0, $t7
    lb    $t3, 0($t2)
    #     symbol = {0: '.', 1: 'b', -1: 'r', 2: 'B', -2: 'R'}[piece]
    beq   $t3, $zero, print_empty
    li    $t6, 2
    beq   $t3, $t6, print_black_king
    li    $t6, -2
    beq   $t3, $t6, print_red_king
    bltz  $t3, print_red
    li    $a0, 98                 # 'b'
    j     print_square
print_black_king:
    li    $a0, 66                 # 'B'
    j     print_square
print_red_king:
    li    $a0, 82                 # 'R'
    j     print_square
print_red:
    li    $a0, 114                # 'r'
    j     print_square
print_empty:
    li    $a0, 46                 # '.'
print_square:
    #     print(symbol, " ", end="")
    li    $v0, 11                 # syscall 11 = print character
    syscall
    li    $a0, 32
    syscall

    #     number = (i // 8) * 4 + (i % 8) // 2 + 1
    srl   $t2, $t7, 3
    sll   $t2, $t2, 2
    andi  $t3, $t7, 7
    srl   $t3, $t3, 1
    addu  $t2, $t2, $t3
    addiu $t2, $t2, 1
    #     print(f"{number:2} ", end="")     (so 1 chu so them mot dau cach)
    slti  $t3, $t2, 10
    beq   $t3, $zero, print_square_number
    li    $a0, 32
    syscall
print_square_number:
    move  $a0, $t2
    li    $v0, 1
    syscall
    li    $a0, 32
    li    $v0, 11
    syscall
    j     next_column
print_light:
    #     print("     ", end="")               (o sang de trong)
    la    $a0, light_cell
    li    $v0, 4
    syscall
next_column:
    addiu $t1, $t1, 1
    slti  $t2, $t1, 8
    bne   $t2, $zero, print_column
    #   print("|") ; print(board_border)
    la    $a0, row_end
    li    $v0, 4
    syscall
    la    $a0, board_border
    syscall
    addiu $t0, $t0, 1
    slti  $t2, $t0, 8
    bne   $t2, $zero, print_row
    # return
    jr    $ra


