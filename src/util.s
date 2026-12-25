.global str_len
.global trim_newline
.global print_u8
.extern print_str

.section .bss
u8_buf: .skip 4

.section .text

/* x0 = puntero a cadena -> devuelve longitud hasta 0 o '\n' en x0 */
str_len:
    mov x1, #0
.Llen_loop:
    ldrb w2, [x0, x1]
    cbz w2, .Llen_done
    cmp w2, #10         /* '\n' */
    beq .Llen_done
    add x1, x1, #1
    b .Llen_loop
.Llen_done:
    mov x0, x1
    ret

/* x0 = puntero a cadena: reemplaza '\n' (0x0A) o '\r' por 0x00 */
trim_newline:
.Ltrim_loop:
    ldrb w1, [x0]
    cbz w1, .Ltrim_done
    cmp w1, #10
    beq .Ltrim_zero
    cmp w1, #13
    beq .Ltrim_zero
    add x0, x0, #1
    b .Ltrim_loop
.Ltrim_zero:
    strb wzr, [x0]
.Ltrim_done:
    ret

print_u8:
    stp x19, x20, [sp, #-16]!
    stp x29, x30, [sp, #-16]!

    and w19, w0, #0xFF          /* asegurar rango 0..255 */
    ldr x20, =u8_buf
    mov x3, #0                  /* longitud generada */

    /* Centenas */
    mov w1, #100
    udiv w2, w19, w1
    cbz w2, .Lu8_tens_only
    add w4, w2, #'0'
    strb w4, [x20, x3]
    add x3, x3, #1
    msub w19, w2, w1, w19       /* resto = val - centenas * 100 */

    /* Si hubo centenas, las decenas siempre se imprimen (ej. 105 -> '0') */
    mov w1, #10
    udiv w2, w19, w1
    add w4, w2, #'0'
    strb w4, [x20, x3]
    add x3, x3, #1
    msub w19, w2, w1, w19
    b .Lu8_units

.Lu8_tens_only:
    /* Sin centenas: imprimir decenas solo si >= 10 */
    mov w1, #10
    udiv w2, w19, w1
    cbz w2, .Lu8_units
    add w4, w2, #'0'
    strb w4, [x20, x3]
    add x3, x3, #1
    msub w19, w2, w1, w19

.Lu8_units:
    add w4, w19, #'0'
    strb w4, [x20, x3]
    add x3, x3, #1

    mov x0, x20
    mov x1, x3
    bl print_str

    ldp x29, x30, [sp], #16
    ldp x19, x20, [sp], #16
    ret
