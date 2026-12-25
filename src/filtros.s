.global aplicar_sepia
.global aplicar_grises
.global aplicar_negativo

.extern bmp_buffer
.extern bmp_file_size
.extern bmp_data_offset
.extern bmp_width
.extern bmp_height
.extern bmp_stride
.extern print_str
.extern read_line
.extern trim_newline
.extern print_u8

.section .rodata
msg_out_prompt:
    .asciz "Ruta absoluta del BMP de salida (ej. /home/randy/Documents/ACYE1A-P2-VD2026-202341660/assets/salida.bmp): "
msg_out_prompt_len = . - msg_out_prompt - 1

msg_px0_hdr:
    .asciz "[Paso 1er pixel] Inicial (R,G,B) -> Final (R,G,B): "
msg_px0_hdr_len = . - msg_px0_hdr - 1

msg_ok_save:
    .asciz "Filtro aplicado y guardado en nuevo BMP correctamente.\n"
msg_ok_save_len = . - msg_ok_save - 1

err_save:
    .asciz "Error: no se pudo crear/escribir el archivo BMP de salida.\n"
err_save_len = . - err_save - 1

nl:
    .asciz "\n"

sep_comma: .asciz ","
sep_arrow: .asciz " -> "

.section .bss
out_path:  .skip 512
px0_orig: .skip 3    /* B, G, R */
px0_new:  .skip 3    /* B', G', R' */

.section .text

/* Nucleo comun para matrices 3x3 escaladas por 1024
   x0 = puntero a 9 coeficientes int32 (fila R, fila G, fila B) */
aplicar_matriz_3x3:
    stp x19, x20, [sp, #-32]!
    stp x21, x22, [sp, #-16]!
    stp x23, x24, [sp, #-16]!
    stp x25, x26, [sp, #-16]!
    stp x27, x28, [sp, #-16]!
    stp x29, x30, [sp, #-16]!

    mov x19, x0

    ldr x0, =bmp_buffer
    ldr x20, [x0]
    ldr x0, =bmp_data_offset
    ldr x21, [x0]
    ldr x0, =bmp_width
    ldr x22, [x0]
    ldr x0, =bmp_height
    ldr x23, [x0]
    ldr x0, =bmp_stride
    ldr x24, [x0]

    add x25, x20, x21
    mov x26, #0

    ldr x0, =px0_orig
    ldrb w1, [x25, #0]          /* B */
    strb w1, [x0, #0]
    ldrb w1, [x25, #1]          /* G */
    strb w1, [x0, #1]
    ldrb w1, [x25, #2]          /* R */
    strb w1, [x0, #2]

.Lrow_loop:
    cmp x26, x23
    bge .Lrows_done

    mov x27, #0
    add x28, x25, x27

.Lcol_loop:
    cmp x27, x22
    bge .Lcol_done

    ldrb w1, [x28, #0]          /* B */
    ldrb w2, [x28, #1]          /* G */
    ldrb w3, [x28, #2]          /* R */

    /* Fila R */
    ldr w4, [x19, #0]
    ldr w5, [x19, #4]
    ldr w6, [x19, #8]
    mul w7, w3, w4
    madd w7, w2, w5, w7
    madd w7, w1, w6, w7
    add w7, w7, #512
    asr w7, w7, #10
    cmp w7, #0
    csel w7, wzr, w7, lt
    mov w12, #255
    cmp w7, w12
    csel w7, w12, w7, gt

    /* Fila G */
    ldr w4, [x19, #12]
    ldr w5, [x19, #16]
    ldr w6, [x19, #20]
    mul w8, w3, w4
    madd w8, w2, w5, w8
    madd w8, w1, w6, w8
    add w8, w8, #512
    asr w8, w8, #10
    cmp w8, #0
    csel w8, wzr, w8, lt
    cmp w8, w12
    csel w8, w12, w8, gt

    /* Fila B */
    ldr w4, [x19, #24]
    ldr w5, [x19, #28]
    ldr w6, [x19, #32]
    mul w9, w3, w4
    madd w9, w2, w5, w9
    madd w9, w1, w6, w9
    add w9, w9, #512
    asr w9, w9, #10
    cmp w9, #0
    csel w9, wzr, w9, lt
    cmp w9, w12
    csel w9, w12, w9, gt

    strb w9, [x28, #0]
    strb w8, [x28, #1]
    strb w7, [x28, #2]

    add x28, x28, #3
    add x27, x27, #1
    b .Lcol_loop

.Lcol_done:
    add x25, x25, x24
    add x26, x26, #1
    b .Lrow_loop

.Lrows_done:
    add x0, x20, x21
    ldr x1, =px0_new
    ldrb w2, [x0, #0]           /* B' */
    strb w2, [x1, #0]
    ldrb w2, [x0, #1]           /* G' */
    strb w2, [x1, #1]
    ldrb w2, [x0, #2]           /* R' */
    strb w2, [x1, #2]

    ldr x0, =msg_px0_hdr
    mov x1, #msg_px0_hdr_len
    bl print_str

    /* Inicial (R,G,B) */
    ldr x19, =px0_orig
    ldrb w0, [x19, #2]
    bl print_u8
    ldr x0, =sep_comma
    mov x1, #1
    bl print_str
    ldrb w0, [x19, #1]
    bl print_u8
    ldr x0, =sep_comma
    mov x1, #1
    bl print_str
    ldrb w0, [x19, #0]
    bl print_u8

    ldr x0, =sep_arrow
    mov x1, #4
    bl print_str

    /* Final (R',G',B') */
    ldr x19, =px0_new
    ldrb w0, [x19, #2]
    bl print_u8
    ldr x0, =sep_comma
    mov x1, #1
    bl print_str
    ldrb w0, [x19, #1]
    bl print_u8
    ldr x0, =sep_comma
    mov x1, #1
    bl print_str
    ldrb w0, [x19, #0]
    bl print_u8

    ldr x0, =nl
    mov x1, #1
    bl print_str

    bl guardar_bmp_salida

    ldp x29, x30, [sp], #16
    ldp x27, x28, [sp], #16
    ldp x25, x26, [sp], #16
    ldp x23, x24, [sp], #16
    ldp x21, x22, [sp], #16
    ldp x19, x20, [sp], #32
    ret

.align 2
mat_sepia:
    .word 402, 787, 194
    .word 357, 702, 172
    .word 279, 547, 134

mat_grises:
    .word 306, 601, 117
    .word 306, 601, 117
    .word 306, 601, 117

aplicar_sepia:
    stp x29, x30, [sp, #-16]!
    ldr x0, =mat_sepia
    bl aplicar_matriz_3x3
    ldp x29, x30, [sp], #16
    ret

aplicar_grises:
    stp x29, x30, [sp, #-16]!
    ldr x0, =mat_grises
    bl aplicar_matriz_3x3
    ldp x29, x30, [sp], #16
    ret

aplicar_negativo:
    stp x19, x20, [sp, #-32]!
    stp x21, x22, [sp, #-16]!
    stp x23, x24, [sp, #-16]!
    stp x25, x26, [sp, #-16]!
    stp x29, x30, [sp, #-16]!

    ldr x0, =bmp_buffer
    ldr x19, [x0]
    ldr x0, =bmp_data_offset
    ldr x20, [x0]
    ldr x0, =bmp_width
    ldr x21, [x0]
    ldr x0, =bmp_height
    ldr x22, [x0]
    ldr x0, =bmp_stride
    ldr x23, [x0]

    add x24, x19, x20
    mov x25, #0

    ldr x0, =px0_orig
    ldrb w1, [x24, #0]
    strb w1, [x0, #0]
    ldrb w1, [x24, #1]
    strb w1, [x0, #1]
    ldrb w1, [x24, #2]
    strb w1, [x0, #2]

.Lneg_row:
    cmp x25, x22
    bge .Lneg_done
    mov x26, #0
    mov x2, x24

.Lneg_col:
    cmp x26, x21
    bge .Lneg_next_row
    ldrb w0, [x2, #0]
    eor w0, w0, #0xFF
    strb w0, [x2, #0]

    ldrb w0, [x2, #1]
    eor w0, w0, #0xFF
    strb w0, [x2, #1]

    ldrb w0, [x2, #2]
    eor w0, w0, #0xFF
    strb w0, [x2, #2]

    add x2, x2, #3
    add x26, x26, #1
    b .Lneg_col

.Lneg_next_row:
    add x24, x24, x23
    add x25, x25, #1
    b .Lneg_row

.Lneg_done:
    /* Guardar primer pixel final (B', G', R') desde bmp_buffer + bmp_data_offset */
    ldr x0, =bmp_buffer
    ldr x0, [x0]
    ldr x1, =bmp_data_offset
    ldr x1, [x1]
    add x0, x0, x1
    ldr x1, =px0_new
    ldrb w2, [x0, #0]
    strb w2, [x1, #0]
    ldrb w2, [x0, #1]
    strb w2, [x1, #1]
    ldrb w2, [x0, #2]
    strb w2, [x1, #2]

    ldr x0, =msg_px0_hdr
    mov x1, #msg_px0_hdr_len
    bl print_str

    /* Inicial (R,G,B) */
    ldr x10, =px0_orig
    ldrb w0, [x10, #2]
    bl print_u8
    ldr x0, =sep_comma
    mov x1, #1
    bl print_str
    ldrb w0, [x10, #1]
    bl print_u8
    ldr x0, =sep_comma
    mov x1, #1
    bl print_str
    ldrb w0, [x10, #0]
    bl print_u8

    ldr x0, =sep_arrow
    mov x1, #4
    bl print_str

    /* Final (R',G',B') */
    ldr x10, =px0_new
    ldrb w0, [x10, #2]
    bl print_u8
    ldr x0, =sep_comma
    mov x1, #1
    bl print_str
    ldrb w0, [x10, #1]
    bl print_u8
    ldr x0, =sep_comma
    mov x1, #1
    bl print_str
    ldrb w0, [x10, #0]
    bl print_u8

    ldr x0, =nl
    mov x1, #1
    bl print_str

    bl guardar_bmp_salida
    ldp x29, x30, [sp], #16
    ldp x25, x26, [sp], #16
    ldp x23, x24, [sp], #16
    ldp x21, x22, [sp], #16
    ldp x19, x20, [sp], #32
    ret

guardar_bmp_salida:
    stp x19, x20, [sp, #-16]!
    stp x29, x30, [sp, #-16]!

    ldr x0, =msg_out_prompt
    mov x1, #msg_out_prompt_len
    bl print_str

    ldr x0, =out_path
    mov x1, #511
    bl read_line

    ldr x0, =out_path
    bl trim_newline

    mov x0, #-100
    ldr x1, =out_path
    mov x2, #0x241
    mov x3, #0x1A4
    mov x8, #56                 /* sys_openat */
    svc #0
    cmp x0, #0
    blt .Lerr_save
    mov x19, x0

    ldr x0, =bmp_data_offset
    ldr x2, [x0]
    ldr x0, =bmp_stride
    ldr x1, [x0]
    ldr x0, =bmp_height
    ldr x3, [x0]
    mul x1, x1, x3
    add x2, x2, x1

    ldr x0, =bmp_buffer
    ldr x1, [x0]
    mov x0, x19
    mov x8, #64                 /* sys_write */
    svc #0

    mov x0, x19
    mov x8, #57                 /* sys_close */
    svc #0

    ldr x0, =msg_ok_save
    mov x1, #msg_ok_save_len
    bl print_str
    b .Lsave_done

.Lerr_save:
    ldr x0, =err_save
    mov x1, #err_save_len
    bl print_str

.Lsave_done:
    ldp x29, x30, [sp], #16
    ldp x19, x20, [sp], #16
    ret
