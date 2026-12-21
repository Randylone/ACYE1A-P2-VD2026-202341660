.global print_str
.global read_line
.text

/* x0 = puntero a cadena, x1 = longitud */
print_str:
    mov x2, x1          /* longitud */
    mov x1, x0          /* buffer */
    mov x0, #1          /* stdout */
    mov x8, #64         /* sys_write */
    svc #0
    ret

/* x0 = buffer destino, x1 = max bytes -> devuelve en x0 bytes leídos */
read_line:
    mov x2, x1          /* max bytes */
    mov x1, x0          /* buffer */
    mov x0, #0          /* stdin */
    mov x8, #63         /* sys_read */
    svc #0
    ret
