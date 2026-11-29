#include <limits.h>
#include <stdbool.h>
#include "defines.h"
#include "graphics.c"
#include "ScoreText.h"
#include "Numbers.h"

#define NULL 0

bool CRTLow = true;
int cursorPos = 80;

float paddlePos = 140;
float ballPos[2] = {160, 140};
float ballVel[2] = {0.03f, -0.03f};

char blocks[16];

bool switchedYBlock = false;
bool switchedYPaddle = false;
bool switchedX = false;

int score = 0;
char *keystates;

/*void print(const char* str, int len) {
    for (int i = 0; i < len; i++) {
        *(vram + (i * 2)) = str[i];
        *(vram + 1 + (i * 2)) = 0b00001111;
    }

    vram += len * 2;

    movCursor(len);
            
    if (vram > 0xB8FA0) {
        vram = (volatile char*)0xB8000;
        
        for (volatile char* i = vram; i < 0xB8FA0; i++) {
            *i = 0;
        }
    }
}

void printOne(unsigned char c) {
    *vram = c;
    *(vram+1) = 0b00001111;
    
    vram += 2;
    
    movCursor(1);
    
    if (vram > 0xB8FA0) {
        vram = (volatile char*)0xB8000;
        
        for (volatile char* i = vram; i < 0xB8FA0; i++) {
            *i = 0;
        }
    }
}*/

void draw() {
    ClearScreen();

    for (char i = 0; i < 16; i++) {
        for (char n = 0; n < 8; n++) {
            if ((blocks[i] >> n) & 0x1) {
                DrawRect(i*20, n*12, 20, 12, (32 + (n * 2)));
            }
        }
    }

    DrawImg(score_header_data, scoreWidth, 0, 0, 10, 10, 48, 8);

    int tempScore = score;
    int count = 0;
    int digits[256];
    do {
        int digit = tempScore % 10;
        digits[count] = digit;
        count += 1;
        tempScore /= 10;
    } while (tempScore > 0);

    int x = 66;
    for (int i = count - 1; i >= 0; i--) {
        DrawImg(numbers_header_data, numbersWidth, digits[i] * 8, 0, x, 10, 8, 8);
        x += 8;
    }

    DrawRect(paddlePos, 190, 40, 10, 0xF);
    
    DrawRect((int)ballPos[0]-4, (int)ballPos[1]-4, 8, 8, 0xF);
}

bool rectCollision(int x1, int y1, int width1, int height1, int x2, int y2, int width2, int height2) {
    if (x1 < (x2 + width2) && (x1 + width1) > x2) {
        if (y1 < (y2 + height2) && (y2 + height2) > y2) {
            return true;
        }
    }
    
    return false;
}

char rotL(unsigned char in, unsigned char num) {
    return ((in << num) | (in >> (8 - num)));
}

char rotR(unsigned char in, unsigned char num) {
    return ((in >> num) | (in << (8 - num)));
}

char sign(float in) {
    if (in < 0) {
        return -1;
    }
    
    return 1;
}

void checkCollisions() {
    if ((ballPos[1]-4) <= 1) {
        if (!switchedYBlock) {
            ballVel[1] = -ballVel[1];
            switchedYBlock = true;
        }
    }

    else {
        if (switchedYBlock) {
            switchedYBlock = false;
        }
    }

    if ((ballPos[0]-4) <= 1 || (ballPos[0]+4) >= 319) {
        ballVel[0] = -ballVel[0];
        switchedX = true;
    }

    else {
        if (switchedX) {
            switchedX = false;
        }
    }

    if ((ballPos[1]+4) >= 199) {
        while (true);
    }
    
    if ((ballPos[1]+4) > 190) {
        if ((ballPos[0]-4) < (paddlePos+40) && (ballPos[0]+4) > (paddlePos)) {
            if (!switchedYPaddle) {
                if ((ballPos[0]-4) > (paddlePos+20) && ballVel[0] < 0) {
                    ballVel[0] = -ballVel[0];
                }

                else if ((ballPos[0]+4) < (paddlePos+20) && ballVel[0] > 0) {
                    ballVel[0] = -ballVel[0];
                }

                ballVel[1] = -ballVel[1];
                switchedYPaddle = true;
            }
        }
        
        else {
            if (switchedYPaddle) {
                switchedYPaddle = false;
            }
        }
    }
    
    else {
        if (switchedYPaddle) {
            switchedYPaddle = false;
        }
    }

    bool collided = false;
    for (int i = 0; i < 16; i++) {
        for (int n = 0; n < 8; n++) {
            if ((blocks[i] >> n) & 0x1) {
                if (rectCollision(ballPos[0]-4, ballPos[1]-4, 10, 10, i*20, n*12, 20, 12)) {
                    if (!switchedYBlock) {
                        ballVel[1] = -ballVel[1];
                        blocks[i] &= rotL(0xFE, n);
                        
                        switchedYBlock = true;
                        collided = true;
                        score += 10;
                        
                        if (((score/10) % 16) == 0) {
                            ballVel[0] += sign(ballVel[0]) * 0.002;
                            ballVel[1] += sign(ballVel[1]) * 0.002;
                        }
                    }
                }
            }
        }
    }
    
    if (!collided && switchedYBlock) {
        switchedYBlock = true;
    }
}

int __attribute__((cdecl)) main(char* keystatePtr, char* audioBuffer, bool reloadBuffer) {
    asm ("mov eax, %0":: "r" (keystatePtr));
    keystates = keystatePtr;

    char outReg = 0;
    asm("mov dx, 0x3CC");
    asm("in al, dx");
    asm("mov %0, al": "=r" (outReg));
    
    if (outReg & 0x1) {
        CRTLow = false;
    }
    
    for (char i = 0; i < 16; i++) {
        blocks[i] = 0b11111111;
    }
    
    for (int i = 0; i < 0xFA00; i++) {
        buffer[i] = 0;
    }

    while (true) {
        unsigned char statusReg = 0;
        asm volatile("mov dx, 0x3DA");
        asm volatile("in al, dx");
        asm volatile("mov %0, al": "=r" (statusReg));
        
        if ((statusReg & 0x8) == 0x8) {
            SwapBuffers();
        }

        /*if (c != NULL) {
            printOne(c);
        }*/
    
        if (keystates[0x1E]) {
            paddlePos -= 0.11;
        }
    
        if (keystates[0x20]) {
            paddlePos += 0.1;
        }

        if (paddlePos + 40 > 320) {
            paddlePos = 0;
        }

        if (paddlePos < 0) {
            paddlePos = 280;
        }
        
        checkCollisions();
        
        ballPos[0] += ballVel[0];
        ballPos[1] += ballVel[1];
    
        draw();
    }
}
