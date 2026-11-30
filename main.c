#include <stdint.h>
#include <stdbool.h>

#define WIDTH  256
#define HEIGHT 256

typedef struct
{
    volatile uint32_t CTRL; /* offset: 0x00 */
} start_t;


// Hardware Memory Map
#define ROM_BASE_ADDR   0x03000000
#define RAM_BASE_ADDR   0x04000000
#define DONE_REG_ADDR   0x05000000
#define START_BASE_ADDR 0x06000000

#define START0 ((start_t *)START_BASE_ADDR)


// Hardware Pointers
#define input_rom  ((volatile uint32_t *)ROM_BASE_ADDR)
#define output_ram ((volatile uint32_t *)RAM_BASE_ADDR)
#define done_reg   ((volatile uint32_t *)DONE_REG_ADDR)


uint32_t *irq(uint32_t *regs, uint32_t irqs);


/* =========================================================
   Obtener un pixel de la ROM
   Cada palabra de 32 bits contiene 4 pixeles:

   [P0][P1][P2][P3]
    MSB         LSB
   ========================================================= */
uint8_t get_pixel(
    volatile uint32_t *input,
    int32_t y,
    int32_t x
)
{
    // Zero padding
    if (y < 0 || y >= HEIGHT ||
        x < 0 || x >= WIDTH)
    {
        return 0;
    }


    // Posición lineal del pixel
    uint32_t pixel_index =
        ((uint32_t)y << 8) + (uint32_t)x;
        // y * 256 + x


    // Cada palabra contiene 4 pixeles
    uint32_t word_index =
        pixel_index >> 2;


    // Posición dentro de la palabra: 0,1,2,3
    uint32_t byte_index =
        pixel_index & 0x3;


    // Leer palabra de 32 bits de ROM
    uint32_t word =
        input[word_index];


    // P0 está en bits [31:24]
    // P1 está en bits [23:16]
    // P2 está en bits [15:8]
    // P3 está en bits [7:0]
    uint32_t shift =
        (3u - byte_index) << 3;


    return (uint8_t)((word >> shift) & 0xFF);
}


/* Valor absoluto sin stdlib.h */
int32_t absolute_value(int32_t value)
{
    if (value < 0)
    {
        return -value;
    }

    return value;
}


/* =========================================================
   Sobel para un solo pixel
   ========================================================= */
uint8_t sobel_pixel(
    volatile uint32_t *input,
    int32_t y,
    int32_t x
)
{
    uint8_t p00 = get_pixel(input, y - 1, x - 1);
    uint8_t p01 = get_pixel(input, y - 1, x);
    uint8_t p02 = get_pixel(input, y - 1, x + 1);

    uint8_t p10 = get_pixel(input, y, x - 1);
    uint8_t p12 = get_pixel(input, y, x + 1);

    uint8_t p20 = get_pixel(input, y + 1, x - 1);
    uint8_t p21 = get_pixel(input, y + 1, x);
    uint8_t p22 = get_pixel(input, y + 1, x + 1);


    int32_t gx =
        -(int32_t)p00
        + (int32_t)p02
        - ((int32_t)p10 << 1)
        + ((int32_t)p12 << 1)
        - (int32_t)p20
        + (int32_t)p22;


    int32_t gy =
        -(int32_t)p00
        - ((int32_t)p01 << 1)
        - (int32_t)p02
        + (int32_t)p20
        + ((int32_t)p21 << 1)
        + (int32_t)p22;


    int32_t magnitude =
        absolute_value(gx)
        + absolute_value(gy);


    // Saturación a 8 bits
    if (magnitude > 255)
    {
        magnitude = 255;
    }


    return (uint8_t)magnitude;
}


/* =========================================================
   Sobel completo

   Calculamos 4 pixeles y los empaquetamos en una
   palabra de 32 bits para guardarlos en RAM.
   ========================================================= */
void sobel(
    volatile uint32_t *input,
    volatile uint32_t *output
)
{
    uint32_t output_index = 0;


    for (int32_t y = 0; y < HEIGHT; y++)
    {
        for (int32_t x = 0; x < WIDTH; x += 4)
        {
            uint8_t p0 =
                sobel_pixel(input, y, x);

            uint8_t p1 =
                sobel_pixel(input, y, x + 1);

            uint8_t p2 =
                sobel_pixel(input, y, x + 2);

            uint8_t p3 =
                sobel_pixel(input, y, x + 3);


            uint32_t packed_word =
                ((uint32_t)p0 << 24) |
                ((uint32_t)p1 << 16) |
                ((uint32_t)p2 << 8)  |
                ((uint32_t)p3);


            output[output_index] =
                packed_word;


            output_index++;
        }
    }
}


/* =========================================================
   MAIN
   ========================================================= */
void main(void)
{
    START0->CTRL = 1;


    /*
     * Sobel
     */
    sobel(input_rom, output_ram);


    // Signal the hardware testbench
    // that processing is complete
    *done_reg = 1;


    while (1); // Halt processor
}


/* =========================================================
   Interrupt handler
   ========================================================= */
uint32_t *irq(uint32_t *regs, uint32_t irqs)
{
    return regs;
}