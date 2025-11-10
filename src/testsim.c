#include <stdio.h>
#include <string.h>

#define UART_CSR        0x80
#define UART_CSR_TXE    0b00000001
#define UART_CSR_RXR    0b00010000
#define UART_DR         0x81

char g_str[] = "Hello world from SDCC";

void NMI_ISR()
{
    return;
}

void IM1_ISR()
{
    return;
}

void prt_c(char ch) __naked
{
    __asm
    ld    iy, #2        ; ret_H, ret_L, ch
    add   iy, sp
    ld    a, (iy)       ; ch
    out   (UART_DR),a
    ret                 ; naked. Need ret here
    __endasm;
}

void prt_str(char *str) __naked
{
    __asm
    ld     iy, #2
    add    iy, sp       ; skip return address

    ld     l, (iy)      ; str low
    ld     h, 1(iy)     ; str high
prt_str_loop:
    ld     a, (hl)
    or     a
    ret    z            ; null character -> ret
    out    (UART_DR), a
    inc    hl
    jp     prt_str_loop
    ret
    __endasm;
}

int main()
{
    char *p = g_str;
    char strbuf[80];

    // while (*p) {
    //     prt_c(*p++);
    // }
    //
    prt_str("\r\n");
    prt_str(g_str);
    prt_str("\r\n");
    sprintf(strbuf, "1 + 2 = %d\r\n", 1+2);
    prt_str(strbuf);
    prt_str("\r\n");
    prt_str("\r\n");

    // jump to Z80Mon
    __asm
    jp    0xE000
    __endasm;


    return 0;
}
