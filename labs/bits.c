#include <stdint.h>
#include <stdio.h>
int main(void){
    uint64_t address = 0x12345678;
    uint64_t page = address & ~UINT64_C(0xfff);
    unsigned offset = address & 0xfff;
    unsigned flags = 0;
    flags |= 1u << 0;
    flags |= 1u << 1;
    flags &= ~(1u << 1);
    printf("page=%llx offset=%x flags=%u\n",
       (unsigned long long)page, offset, flags);
    return 0;
}