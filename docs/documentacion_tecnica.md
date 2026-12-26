# Editor de Imágenes BMP en ARM64 Assembly (ACYE1A-P2)

**Repositorio:** `ACYE1A-P2-VD2026-202341660`

**Entorno:** Fedora 45, toolchain `aarch64-linux-gnu`, emulación con `qemu-aarch64`

**Restricción clave:** Implementación modular en ensamblador ARM64 puro usando `syscall` manuales (sin `libc`).

## 1. Arquitectura Modular del Proyecto

El código fuente está organizado en `src/` bajo la convención de llamadas **AAPCS64** (preservación de registros `x19–x28`, `x29` y `x30`):

| Módulo | Responsabilidad | 
| ----- | ----- | 
| `src/main.s` | Bucle del menú interactivo (opciones `1` a `6`) y despacho de funciones. | 
| `src/io.s` | Entrada/salida manual mediante llamadas al sistema (`sys_read`, `sys_write`, `sys_openat`, `sys_close`). | 
| `src/bmp.s` | Lectura, validación de cabeceras BMP (`BITMAPFILEHEADER` / `BITMAPINFOHEADER`), cálculo de `stride`/`padding` y carga en memoria. | 
| `src/filtros.s` | Núcleo de transformación matricial $3 \times 3$ en punto fijo (Sepia y Escala de grises), filtro Negativo (`XOR 0xFF`), impresión del primer píxel y guardado de salida. | 
| `src/lsb.s` | Esteganografía LSB: ocultación y extracción de mensajes ASCII con delimitador nulo (`0x00`), validación de capacidad y límite de 100 caracteres. | 
| `src/util.s` | Utilidades auxiliares (`trim_newline`, `str_len`, y `print_u8` para conversión de bytes sin signo a ASCII decimal). | 

### Flujo General del Programa

1. Solicita la ruta absoluta del archivo BMP de entrada.

2. Valida la firma `"BM"`, profundidad de color (24 bits) y ausencia de compresión.

3. Calcula el `stride` de cada fila y carga la imagen en el buffer de trabajo.

4. Muestra el menú principal:

   * `1.` Aplicar filtro sepia

   * `2.` Aplicar escala de grises

   * `3.` Aplicar negativo fotográfico

   * `4.` Ocultar mensaje en la imagen (LSB)

   * `5.` Extraer mensaje de la imagen (LSB)

   * `6.` Salir

5. Para los filtros (`1–3`), imprime en consola la transformación decimal del primer píxel `(R, G, B) -> (R', G', B')` y solicita una ruta absoluta de salida para no sobrescribir el archivo original.

## 2. Estructura de Cabeceras BMP y Cálculo de Padding

El formato BMP de 24 bits sin compresión almacena los píxeles en orden **`B, G, R`** (3 bytes por píxel). Cada fila de la matriz de píxeles debe estar alineada a un múltiplo de **4 bytes**.

* **Bytes útiles por fila:**
  

  $$
  \text{width\_bytes} = \text{width} \times 3
  $$

* **Stride (bytes totales por fila incluyendo padding):**
  

  $$
  \text{stride} = (\text{width} \times 3 + 3) \mathbin{\&} \sim 3
  $$

* **Padding por fila:**
  

  $$
  \text{padding} = \text{stride} - \text{width\_bytes}
  $$

* **Tamaño de la matriz de píxeles:**
  

  $$
  \text{image\_size} = \text{stride} \times \text{height}
  $$

En todos los filtros y en las operaciones LSB se recorren únicamente los `width_bytes` útiles por fila y se avanza el puntero en `stride` al pasar a la siguiente fila, preservando el relleno de alineación.

## 3. Fórmulas de Filtros (Punto Fijo, Factor $1024$)

Para evitar instrucciones de punto flotante, los coeficientes de las matrices $3 \times 3$ se escalan por $1024 = 2^{10}$. El redondeo al entero más cercano y la división se realizan con:

$$
C' = \text{clamp}_{[0, 255]}\!\left(\frac{a \cdot R + b \cdot G + c \cdot B + 512}{1024}\right)
$$

En ARM64, esto se implementa con `mul`, `madd`, `add w, w, #512`, `asr w, w, #10` y saturación mediante `cmp` + `csel`.

### 3.1 Filtro Sepia (`mat_sepia`)

$$
\begin{pmatrix} R' \\ G' \\ B' \end{pmatrix} = \frac{1}{1024} \begin{pmatrix} 402 & 787 & 194 \\ 357 & 702 & 172 \\ 279 & 547 & 134 \end{pmatrix} \begin{pmatrix} R \\ G \\ B \end{pmatrix}
$$

### 3.2 Escala de Grises (`mat_grises`)

$$
\begin{pmatrix} R' \\ G' \\ B' \end{pmatrix} = \frac{1}{1024} \begin{pmatrix} 306 & 601 & 117 \\ 306 & 601 & 117 \\ 306 & 601 & 117 \end{pmatrix} \begin{pmatrix} R \\ G \\ B \end{pmatrix}
$$

### 3.3 Negativo Fotográfico

Inversión bit a bit de cada canal (`B`, `G`, `R`) equivalente a $255 - C$:

$$
R' = R \oplus \text{0xFF}, \quad G' = G \oplus \text{0xFF}, \quad B' = B \oplus \text{0xFF}
$$

## 4. Esteganografía LSB (Least Significant Bit)

### 4.1 Ocultación de Mensaje

* **Empaquetado:** cada carácter ASCII (8 bits, del bit 0 al bit 7) se distribuye en el bit menos significativo de 8 bytes útiles consecutivos de color (`B, G, R`), saltando el *padding*.

* **Modificación por byte:**
  

  $$
  \text{byte}' = (\text{byte} \mathbin{\&} \text{0xFE}) \mid \text{bit\_mensaje}
  $$

* **Delimitador:** al finalizar el texto se escribe el byte nulo `0x00` (8 bits en `0`).

* **Validación de capacidad:** antes de escribir se comprueba:
  

  $$
  (\text{longitud} + 1) \times 8 \le \text{width} \times \text{height} \times 3
  $$

### 4.2 Extracción de Mensaje

* Lee bloques de 8 bytes útiles consecutivos reconstruyendo cada carácter ASCII desde el bit 0 hasta el bit 7.

* Se detiene al encontrar el delimitador nulo `0x00`.

* Si no aparece `0x00` dentro de los primeros **100 caracteres**, aborta con mensaje de error controlado.

## 5. Registro de Pruebas y Evidencias

| Caso de Prueba | Entrada / Acción | Resultado Esperado | Estado | 
| ----- | ----- | ----- | ----- | 
| Compilación y enlace | `make && make run` | Genera `build/editor_bmp` sin errores y ejecuta en `qemu-aarch64`. | Aprobado | 
| Carga de BMP válido | `assets/fprueba.bmp` (`400x283x24`, offset `138`) | Valida cabeceras y carga en memoria correctamente. | Aprobado | 
| Filtro Sepia (opción `1`) | `fprueba.bmp` $\to$ `fpruebaS1.bmp` | 1er píxel: `(192,181,222) -> (255,228,178)` (tonos cálidos). | Aprobado | 
| Filtro Escala de grises (opción `2`) | `fprueba.bmp` | Canales `R' = G' = B'` en la transformación matricial. | Aprobado | 
| Negativo fotográfico (opción `3`) | `fprueba.bmp` $\to$ `fpruebaS3n.bmp` | 1er píxel: `(192,181,222) -> (63,74,33)` (`255 - C`), SHA-256 consistente entre ejecuciones (`bca5832e...d2b8f6`). | Aprobado | 
| Esteganografía LSB (opciones `4` y `5`) | Ocultar y extraer mensaje ASCII | Recupera el texto exacto y se detiene en `0x00`. | Aprobado | 
| Salida limpia (opción `6`) | Seleccionar `6` | Cierra el menú y retorna al shell sin errores. | Aprobado | 

## 6. Verificación de Integridad (Negativo)

Comparación mediante `file` y `sha256sum` sobre `assets/fprueba.bmp` y sus salidas de negativo:

* `assets/fprueba.bmp`: `PC bitmap, Windows 98/2000 and newer format, 400 x 283 x 24, cbSize 342882, bits offset 138`

* `assets/fpruebaS3a.bmp`: `PC bitmap, Windows 98/2000 and newer format, 400 x 283 x 24, cbSize 342882, bits offset 138`

* SHA-256 (`fpruebaS3a.bmp` y `fpruebaS3n.bmp`): `bca5832e3bcffabbcb11ffe76fc4316e5c6a3d70fa40a68383aa76fa37d2b8f6`

## 7. Compilación y Ejecución

```
make          # Ensambla src/*.s y enlaza build/editor_bmp (-nostdlib)
make run      # Ejecuta build/editor_bmp con qemu-aarch64
make clean    # Limpia archivos objeto y binario en build/

```