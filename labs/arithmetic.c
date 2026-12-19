#include <stdio.h>

extern long asm_add(long a, long b);
extern long asm_subtract(long a, long b);
extern long asm_multiply(long a, long b);
extern long asm_divide(long a, long b);
extern long asm_remainder(long a, long b);

int main(void) {
    printf("add=%ld\n", asm_add(20, 22));
    printf("subtract=%ld\n", asm_subtract(20, 22));
    printf("multiply=%ld\n", asm_multiply(20, 22));
    printf("divide=%ld\n", asm_divide(42, 8));
    printf("remainder=%ld\n", asm_remainder(42, 8));

    return 0;
}