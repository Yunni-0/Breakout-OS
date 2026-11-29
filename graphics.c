#include "ScoreText.h"
#include "stdbool.h"

volatile unsigned char* vram = (volatile unsigned char*)0xA0000;
unsigned char buffer[0xFA00];

void ClearScreen() {
    asm volatile("mov ecx, 16000");
    asm volatile("mov edi, %0":: "r" (buffer));
    asm volatile("xor eax, eax");
    asm volatile("cld");
    asm volatile("rep stosd");
}

void DrawRect(int x, int y, int width, int height, unsigned char color) {
    for (int i = y; i < y + height; i++) {
        for (int n = x; n < x + width; n++) {
            buffer[i*320 + n] = color;
        }
    }
}

void SwapBuffers() {
    asm volatile("mov esi, %0":: "r" (buffer));
    asm volatile("mov ecx, 16000");
    asm volatile("mov edi, 0xA0000");
    asm volatile("cld");
    asm volatile("rep movsd");
}

void DrawImg(char* fileData, int fileWidth, int srcX, int srcY, int destX, int destY, int width, int height) {
    char *data = fileData + (((srcY * fileWidth) + srcX)) * 4;

    for (int i = 0; i < height; i++) {
        for (int n = 0; n < width; n++) {
            unsigned char pixel[3];
            HEADER_PIXEL(data, pixel);

            if (pixel[0] == 0 || pixel[1] == 0 || pixel[2] == 0) {
                buffer[((destY + i) * 320) + (destX + n)] = 0xF;
            }
        }

        data += (fileWidth - width) * 4;
    }
}
