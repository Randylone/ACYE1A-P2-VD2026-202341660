.global _start
.extern print_str
.extern read_line
.extern str_len
.extern trim_newline
.extern bmp_cargar_y_validar
.extern aplicar_sepia
.extern aplicar_grises
.extern aplicar_negativo
.extern ocultar_mensaje_lsb
.extern extraer_mensaje_lsb

.section .rodata
msg_ruta:
    .asciz "Ingrese la ruta absoluta del archivo BMP: "
msg_ruta_len = . - msg_ruta - 1

err_ruta:
    .asciz "Error: la ruta debe ser absoluta (iniciar con '/').\n"
err_ruta_len = . - err_ruta - 1

menu_txt:
    .asciz "\n==== MENU PRINCIPAL ====\n1. Aplicar filtro sepia\n2. Aplicar escala de grises\n3. Aplicar negativo fotografico\n4. Ocultar mensaje en la imagen\n5. Extraer mensaje de la imagen\n6. Salir\n========================\nSeleccione una opcion: "
menu_txt_len = . - menu_txt - 1

msg_pendiente:
    .asciz "Opcion valida (modulo pendiente de conectar).\n"
msg_pendiente_len = . - msg_pendiente - 1

err_opcion:
    .asciz "Opcion invalida. Intente de nuevo.\n"
err_opcion_len = . - err_opcion - 1

.section .bss
ruta_buf:   .skip 512
opt_buf:    .skip 16

.section .text
_start:
.Lpedir_ruta:
    ldr x0, =msg_ruta
    mov x1, #msg_ruta_len
    bl print_str

    ldr x0, =ruta_buf
    mov x1, #511
    bl read_line

    ldr x0, =ruta_buf
    bl trim_newline

    /* Validar que inicie con '/' (0x2F) */
    ldr x0, =ruta_buf
    ldrb w1, [x0]
    cmp w1, #'/'
    bne .Lerr_ruta

    ldr x0, =ruta_buf
    bl bmp_cargar_y_validar
    cmp x0, #0
    bne .Lpedir_ruta
    b .Lmenu_loop

    ldr x0, =err_ruta
    mov x1, #err_ruta_len
    bl print_str
    b .Lpedir_ruta

.Lerr_ruta:
    ldr x0, =err_ruta
    mov x1, #err_ruta_len
    bl print_str
    b .Lpedir_ruta

.Lmenu_loop:
    ldr x0, =menu_txt
    mov x1, #menu_txt_len
    bl print_str

    ldr x0, =opt_buf
    mov x1, #15
    bl read_line

    ldr x0, =opt_buf
    ldrb w1, [x0]

    cmp w1, #'6'
    beq .Lsalir

    cmp w1, #'1'
    beq .Lop_sepia
    cmp w1, #'2'
    beq .Lop_grises
    cmp w1, #'3'
    beq .Lop_negativo
    cmp w1, #'4'
    beq .Lop_ocultar
    cmp w1, #'5'
    beq .Lop_extraer

    cmp w1, #'1'
    blt .Lopc_invalida
    cmp w1, #'5'
    bgt .Lopc_invalida

    ldr x0, =msg_pendiente
    mov x1, #msg_pendiente_len
    bl print_str
    b .Lmenu_loop

.Lop_sepia:
    bl aplicar_sepia
    b .Lmenu_loop
.Lop_grises:
    bl aplicar_grises
    b .Lmenu_loop
.Lop_negativo:
    bl aplicar_negativo
    b .Lmenu_loop
.Lop_ocultar:
    bl ocultar_mensaje_lsb
    b .Lmenu_loop
.Lop_extraer:
    bl extraer_mensaje_lsb
    b .Lmenu_loop

.Lopc_invalida:
    ldr x0, =err_opcion
    mov x1, #err_opcion_len
    bl print_str
    b .Lmenu_loop

.Lsalir:
    mov x0, #0
    mov x8, #93
    svc #0
