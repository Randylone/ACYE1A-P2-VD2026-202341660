.global ocultar_mensaje_lsb
.global extraer_mensaje_lsb

.extern bmp_buffer
.extern bmp_data_offset
.extern bmp_width
.extern bmp_height
.extern bmp_stride
.extern print_str
.extern read_line
.extern trim_newline
.extern str_len

.section .rodata
msg_lsb_prompt:
    .asciz "Ingrese el mensaje ASCII a ocultar (sin byte nulo): "
msg_lsb_prompt_len = . - msg_lsb_prompt - 1

err_lsb_cap:
    .asciz "Error LSB: la imagen no tiene capacidad suficiente para el mensaje.\n"
err_lsb_cap_len = . - err_lsb_cap - 1

err_lsb_empty:
    .asciz "Error LSB: el mensaje no puede estar vacio.\n"
err_lsb_empty_len = . - err_lsb_empty - 1

msg_lsb_ok:
    .asciz "Mensaje ocultado en LSB. Ahora se guardara el BMP de salida.\n"
msg_lsb_ok_len = . - msg_lsb_ok - 1

msg_out_lsb_prompt:
    .asciz "Ruta absoluta del BMP de salida (ej. /home/randy/Documents/ACYE1A-P2-VD2026-202341660/assets/oculto.bmp): "
msg_out_lsb_prompt_len = . - msg_out_lsb_prompt - 1

err_save_lsb:
    .asciz "Error: no se pudo crear/escribir el archivo BMP de salida.\n"
err_save_lsb_len = . - err_save_lsb - 1

msg_ext_hdr:
    .asciz "Mensaje extraido: "
msg_ext_hdr_len = . - msg_ext_hdr - 1

err_ext_limit:
    .asciz "\nError LSB: no se encontro delimitador nulo (0x00) dentro del limite de 100 caracteres.\n"
err_ext_limit_len = . - err_ext_limit - 1

nl_lsb:
    .asciz "\n"

.section .bss
msg_buf:      .skip 1024
out_lsb_path: .skip 512
ext_buf:      .skip 128

.section .text

/* Helper interno: avanza el cursor (x19=fila_ptr, x20=col_byte, x21=row, x22=width_bytes, x23=stride, x24=height)
   en 1 byte util de color, saltando padding. Devuelve puntero en x0, o 0 si se agoto la imagen. */
lsb_next_byte_ptr:
    cmp x21, x24
    bge .Llsb_eof
    add x0, x19, x20
    add x20, x20, #1
    cmp x20, x22
    blt .Llsb_ptr_ok
    mov x20, #0
    add x19, x19, x23
    add x21, x21, #1
.Llsb_ptr_ok:
    ret
.Llsb_eof:
    mov x0, #0
    ret

/* Ocultar mensaje ASCII en LSB y guardar en nuevo BMP */
ocultar_mensaje_lsb:
    stp x19, x20, [sp, #-32]!
    stp x21, x22, [sp, #-16]!
    stp x23, x24, [sp, #-16]!
    stp x25, x26, [sp, #-16]!
    stp x27, x28, [sp, #-16]!
    stp x29, x30, [sp, #-16]!

    ldr x0, =msg_lsb_prompt
    mov x1, #msg_lsb_prompt_len
    bl print_str

    ldr x0, =msg_buf
    mov x1, #1023
    bl read_line

    ldr x0, =msg_buf
    bl trim_newline

    ldr x0, =msg_buf
    bl str_len
    mov x25, x0                 /* longitud del mensaje */
    cbz x25, .Lerr_empty

    /* Validar capacidad: (len + 1) * 8 <= width * height * 3 */
    add x0, x25, #1
    lsl x0, x0, #3              /* bits requeridos */

    ldr x1, =bmp_width
    ldr x1, [x1]
    ldr x2, =bmp_height
    ldr x2, [x2]
    mul x1, x1, x2
    mov x2, #3
    mul x1, x1, x2              /* bytes utiles disponibles */

    cmp x0, x1
    bgt .Lerr_cap

    /* Inicializar cursor de matriz con padding */
    ldr x0, =bmp_buffer
    ldr x19, [x0]
    ldr x0, =bmp_data_offset
    ldr x0, [x0]
    add x19, x19, x0            /* fila_ptr */
    mov x20, #0                 /* col_byte */
    mov x21, #0                 /* row */

    ldr x0, =bmp_width
    ldr x22, [x0]
    mov x2, #3
    mul x22, x22, x2            /* width_bytes */

    ldr x0, =bmp_stride
    ldr x23, [x0]

    ldr x0, =bmp_height
    ldr x24, [x0]

    ldr x26, =msg_buf
    mov x27, #0                 /* indice caracter */

.Lenc_char_loop:
    cmp x27, x25
    bgt .Lenc_done              /* incluye escribir el caracter nulo en x27 == x25 */

    cmp x27, x25
    beq .Lchar_is_null
    ldrb w28, [x26, x27]
    b .Lencode_8bits
.Lchar_is_null:
    mov w28, #0

.Lencode_8bits:
    mov x2, #0                  /* bit 0..7 */
.Lenc_bit_loop:
    cmp x2, #8
    bge .Lenc_next_char

    stp x2, x30, [sp, #-16]!
    bl lsb_next_byte_ptr
    ldp x2, x30, [sp], #16
    cbz x0, .Lerr_cap

    ldrb w3, [x0]
    and w3, w3, #0xFE           /* pixel AND 0xFE */
    lsr w4, w28, w2
    and w4, w4, #1              /* bit_mensaje */
    orr w3, w3, w4
    strb w3, [x0]

    add x2, x2, #1
    b .Lenc_bit_loop

.Lenc_next_char:
    add x27, x27, #1
    b .Lenc_char_loop

.Lenc_done:
    ldr x0, =msg_lsb_ok
    mov x1, #msg_lsb_ok_len
    bl print_str

    /* Guardar en archivo BMP nuevo */
    ldr x0, =msg_out_lsb_prompt
    mov x1, #msg_out_lsb_prompt_len
    bl print_str

    ldr x0, =out_lsb_path
    mov x1, #511
    bl read_line

    ldr x0, =out_lsb_path
    bl trim_newline

    mov x0, #-100
    ldr x1, =out_lsb_path
    mov x2, #0x241              /* O_WRONLY|O_CREAT|O_TRUNC */
    mov x3, #0x1A4              /* 0644 */
    mov x8, #56                 /* sys_openat */
    svc #0
    cmp x0, #0
    blt .Lerr_save_lsb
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
    b .Lenc_ret

.Lerr_empty:
    ldr x0, =err_lsb_empty
    mov x1, #err_lsb_empty_len
    bl print_str
    b .Lenc_ret

.Lerr_cap:
    ldr x0, =err_lsb_cap
    mov x1, #err_lsb_cap_len
    bl print_str
    b .Lenc_ret

.Lerr_save_lsb:
    ldr x0, =err_save_lsb
    mov x1, #err_save_lsb_len
    bl print_str

.Lenc_ret:
    ldp x29, x30, [sp], #16
    ldp x27, x28, [sp], #16
    ldp x25, x26, [sp], #16
    ldp x23, x24, [sp], #16
    ldp x21, x22, [sp], #16
    ldp x19, x20, [sp], #32
    ret

/* Extraer mensaje ASCII desde LSB (limite 100 caracteres) */
extraer_mensaje_lsb:
    stp x19, x20, [sp, #-32]!
    stp x21, x22, [sp, #-16]!
    stp x23, x24, [sp, #-16]!
    stp x25, x26, [sp, #-16]!
    stp x27, x28, [sp, #-16]!
    stp x29, x30, [sp, #-16]!

    ldr x0, =bmp_buffer
    ldr x19, [x0]
    ldr x0, =bmp_data_offset
    ldr x0, [x0]
    add x19, x19, x0
    mov x20, #0
    mov x21, #0

    ldr x0, =bmp_width
    ldr x0, [x0]
    mov x2, #3
    mul x22, x0, x2

    ldr x0, =bmp_stride
    ldr x23, [x0]

    ldr x0, =bmp_height
    ldr x24, [x0]

    ldr x25, =ext_buf
    mov x26, #0                 /* contador caracteres (max 100) */

.Ldec_char_loop:
    cmp x26, #100
    bge .Lerr_ext_limit

    mov w27, #0                 /* byte reconstruido */
    mov x2, #0                  /* bit 0..7 */

.Ldec_bit_loop:
    cmp x2, #8
    bge .Ldec_char_ready

    stp x2, x30, [sp, #-16]!
    bl lsb_next_byte_ptr
    ldp x2, x30, [sp], #16
    cbz x0, .Lerr_ext_limit

    ldrb w3, [x0]
    and w3, w3, #1
    lsl w3, w3, w2
    orr w27, w27, w3

    add x2, x2, #1
    b .Ldec_bit_loop

.Ldec_char_ready:
    cbz w27, .Ldec_print_msg
    strb w27, [x25, x26]
    add x26, x26, #1
    b .Ldec_char_loop

.Ldec_print_msg:
    ldr x0, =msg_ext_hdr
    mov x1, #msg_ext_hdr_len
    bl print_str

    mov x0, x25
    mov x1, x26
    bl print_str

    ldr x0, =nl_lsb
    mov x1, #1
    bl print_str
    b .Ldec_ret

.Lerr_ext_limit:
    ldr x0, =err_ext_limit
    mov x1, #err_ext_limit_len
    bl print_str

.Ldec_ret:
    ldp x29, x30, [sp], #16
    ldp x27, x28, [sp], #16
    ldp x25, x26, [sp], #16
    ldp x23, x24, [sp], #16
    ldp x21, x22, [sp], #16
    ldp x19, x20, [sp], #32
    ret
