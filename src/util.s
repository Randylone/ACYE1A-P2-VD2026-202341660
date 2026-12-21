.global str_len
.global trim_newline
.text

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
