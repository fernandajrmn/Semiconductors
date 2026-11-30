#include <stdio.h>
#include <stdlib.h>
#include <stdint.h>


//Macros para el tamano
#define WIDTH 256
#define HEIGHT 256



//Fcn para regresar el valor del pixel y agregar padding
uint8_t get_pixel(uint8_t *input, int y, int x)
{
    if (y >= 0 && y < HEIGHT &&
        x >= 0 && x < WIDTH)
    {
        return *(input + y * WIDTH + x);
    }

    return 0;
}


void sobel(uint8_t *input, uint8_t *output)
{
    for (int y = 0; y < HEIGHT; y++) {
        for (int x = 0; x < WIDTH; x++) {

            uint8_t p00 = get_pixel(input, y - 1, x - 1);
            uint8_t p01 = get_pixel(input, y - 1, x);
            uint8_t p02 = get_pixel(input, y - 1, x + 1);

            uint8_t p10 = get_pixel(input, y, x - 1);
            uint8_t p11 = get_pixel(input, y, x);
            uint8_t p12 = get_pixel(input, y, x + 1);

            uint8_t p20 = get_pixel(input, y + 1, x - 1);
            uint8_t p21 = get_pixel(input, y + 1, x);
            uint8_t p22 = get_pixel(input, y + 1, x + 1);

            int gx =
                -p00 + p02
                -2 * p10 + 2 * p12
                -p20 + p22;

            int gy =
                -p00 - 2 * p01 - p02
                +p20 + 2 * p21 + p22;

            int magnitude = abs(gx) + abs(gy);

            if (magnitude > 255) {
                magnitude = 255;
            }

            *(output + y * WIDTH + x) = (uint8_t)magnitude;
        }
    }
}


int main(void)
{
    uint8_t input[WIDTH * HEIGHT];
    uint8_t output[WIDTH * HEIGHT];

    FILE *file_in = fopen("Lena.raw", "rb");

    if (file_in == NULL) {
        printf("Error opening input file\n");
        return 1;
    }

    size_t pixels_read = fread(
        input,
        sizeof(uint8_t),
        WIDTH * HEIGHT,
        file_in
    );

    if (pixels_read != WIDTH * HEIGHT) {
        printf("Error reading image\n");
        fclose(file_in);
        return 1;
    }

    fclose(file_in);


    sobel(input, output);


    FILE *file_out = fopen("lena_edge_c.raw", "wb");

    if (file_out == NULL) {
        printf("Error opening output file\n");
        return 1;
    }

    size_t pixels_written = fwrite(
        output,
        sizeof(uint8_t),
        WIDTH * HEIGHT,
        file_out
    );

    if (pixels_written != WIDTH * HEIGHT) {
        printf("Error writing output image\n");
        fclose(file_out);
        return 1;
    }

    fclose(file_out);

    printf("Sobel completed successfully\n");

    return 0;
}