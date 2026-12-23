.global bmp_cargar_y_validar
.global bmp_cerrar
.global bmp_buffer
.global bmp_fd
.global bmp_file_size
.global bmp_data_offset
.global bmp_width
.global bmp_height
.global bmp_stride
.global bmp_img_size

.extern print_str
.extern str_len

.section .rodata
err_open:
    .asciz "Error: no se pudo abrir el archivo BMP (verifique ruta o permisos).\n"
err_open_len = . - err_open - 1

err_read_hdr:
    .asciz "Error: no se pudo leer la cabecera BMP completa.\n"
err_read_hdr_len = . - err_read_hdr - 1

err_sig:
    .asciz "Error BMP: la firma no es 'BM'.\n"
err_sig_len = . - err_sig - 1

err_bpp:
    .asciz "Error BMP: solo se soportan imagenes de 24 bits por pixel.\n"
err_bpp_len = . - err_bpp - 1

err_comp:
    .asciz "Error BMP: la imagen no debe estar comprimida (compresion != 0).\n"
err_comp_len = . - err_comp - 1

err_dims:
    .asciz "Error BMP: ancho y alto deben ser mayores que 0.\n"
err_dims_len = . - err_dims - 1

err_offset:
    .asciz "Error BMP: offset de pixeles invalido.\n"
err_offset_len = . - err_offset - 1

err_mmap:
    .asciz "Error: fallo al reservar memoria con mmap.\n"
err_mmap_len = . - err_mmap - 1

msg_bmp_ok:
    .asciz "BMP validado y cargado en memoria correctamente.\n"
msg_bmp_ok_len = . - msg_bmp_ok - 1

.section .bss
.align 3
bmp_fd:          .skip 8
bmp_file_size:   .skip 8
bmp_data_offset: .skip 8
bmp_width:       .skip 8
bmp_height:      .skip 8
bmp_stride:      .skip 8
bmp_img_size:    .skip 8
bmp_buffer:      .skip 8
hdr_buf:         .skip 64

.section .text

/* x0 = puntero a ruta absoluta (null-terminated) -> x0 = 0 OK, -1 error */
bmp_cargar_y_validar:
    stp x19, x20, [sp, #-32]!
    stp x21, x22, [sp, #-16]!
    stp x29, x30, [sp, #-16]!

    mov x19, x0                 /* guardar ruta */

    /* openat(AT_FDCWD=-100, pathname=x19, flags=O_RDONLY=0, mode=0) */
    mov x0, #-100
    mov x1, x19
    mov x2, #0
    mov x3, #0
    mov x8, #56                 /* sys_openat en ARM64 Linux */
    svc #0
    cmp x0, #0
    blt .Lerr_open

    mov x20, x0                 /* fd */
    ldr x1, =bmp_fd
    str x20, [x1]

    /* Leer 54 bytes de cabecera */
    mov x0, x20
    ldr x1, =hdr_buf
    mov x2, #54
    mov x8, #63                 /* sys_read */
    svc #0
    cmp x0, #54
    blt .Lerr_read_hdr

    ldr x21, =hdr_buf

    /* 1. Validar firma "BM" (0x00..0x01) */
    ldrb w2, [x21, #0]
    ldrb w3, [x21, #1]
    cmp w2, #'B'
    bne .Lerr_sig
    cmp w3, #'M'
    bne .Lerr_sig

    /* Leer file_size (0x02, 4 bytes Little-Endian) */
    ldr w4, [x21, #2]
    ldr x1, =bmp_file_size
    str x4, [x1]

    /* Leer data_offset (0x0A, 4 bytes Little-Endian) */
    ldr w5, [x21, #10]
    cmp w5, #54
    blt .Lerr_offset
    ldr x1, =bmp_data_offset
    str x5, [x1]

    /* Leer width (0x12) y height (0x16) */
    ldr w6, [x21, #18]
    ldr w7, [x21, #22]
    cbz w6, .Lerr_dims
    cbz w7, .Lerr_dims
    cmp w6, #0
    ble .Lerr_dims
    cmp w7, #0
    ble .Lerr_dims

    ldr x1, =bmp_width
    str x6, [x1]
    ldr x1, =bmp_height
    str x7, [x1]

    /* 2. Validar bits por pixel == 24 (0x1C, 2 bytes) */
    ldrh w8, [x21, #28]
    cmp w8, #24
    bne .Lerr_bpp

    /* 3. Validar compresion == 0 (0x1E, 4 bytes) */
    ldr w9, [x21, #30]
    cbnz w9, .Lerr_comp

    /* Calcular stride = 4 * ((width * 3 + 3) / 4) */
    mov x10, x6
    mov x11, #3
    mul x10, x10, x11
    add x10, x10, #3
    lsr x10, x10, #2
    lsl x10, x10, #2            /* stride */

    ldr x1, =bmp_stride
    str x10, [x1]

    mul x11, x10, x7            /* img_size = stride * height */
    ldr x1, =bmp_img_size
    str x11, [x1]

    /* Tamaño total a mapear: offset + img_size (mínimo 4 MB para holgura) */
    add x22, x5, x11
    mov x12, #(4 * 1024 * 1024)
    cmp x22, x12
    csel x22, x12, x22, lt

    /* mmap(NULL, len=x22, PROT_READ|PROT_WRITE=3, MAP_PRIVATE|MAP_ANONYMOUS=0x22, -1, 0) */
    mov x0, #0
    mov x1, x22
    mov x2, #3
    mov x3, #0x22
    mov x4, #-1
    mov x5, #0
    mov x8, #222                /* sys_mmap */
    svc #0
    cmn x0, #4096
    bhi .Lerr_mmap

    ldr x1, =bmp_buffer
    str x0, [x1]

    /* Volver al inicio del archivo con lseek(fd, 0, SEEK_SET=0) */
    mov x0, x20
    mov x1, #0
    mov x2, #0
    mov x8, #62                 /* sys_lseek */
    svc #0

    /* Leer archivo completo al buffer */
    ldr x1, =bmp_buffer
    ldr x1, [x1]
    mov x0, x20
    mov x2, x22
    mov x8, #63                 /* sys_read */
    svc #0

    /* Cerrar fd */
    mov x0, x20
    mov x8, #57                 /* sys_close */
    svc #0

    ldr x0, =msg_bmp_ok
    mov x1, #msg_bmp_ok_len
    bl print_str

    mov x0, #0
    b .Ldone

.Lerr_open:
    ldr x0, =err_open
    mov x1, #err_open_len
    bl print_str
    b .Lerr_close_fail

.Lerr_read_hdr:
    ldr x0, =err_read_hdr
    mov x1, #err_read_hdr_len
    bl print_str
    b .Lerr_close_fail

.Lerr_sig:
    ldr x0, =err_sig
    mov x1, #err_sig_len
    bl print_str
    b .Lerr_close_fail

.Lerr_offset:
    ldr x0, =err_offset
    mov x1, #err_offset_len
    bl print_str
    b .Lerr_close_fail

.Lerr_dims:
    ldr x0, =err_dims
    mov x1, #err_dims_len
    bl print_str
    b .Lerr_close_fail

.Lerr_bpp:
    ldr x0, =err_bpp
    mov x1, #err_bpp_len
    bl print_str
    b .Lerr_close_fail

.Lerr_comp:
    ldr x0, =err_comp
    mov x1, #err_comp_len
    bl print_str
    b .Lerr_close_fail

.Lerr_mmap:
    ldr x0, =err_mmap
    mov x1, #err_mmap_len
    bl print_str

.Lerr_close_fail:
    mov x0, x20
    mov x8, #57
    svc #0
    mov x0, #-1

.Ldone:
    ldp x29, x30, [sp], #16
    ldp x21, x22, [sp], #16
    ldp x19, x20, [sp], #32
    ret

bmp_cerrar:
    ret
