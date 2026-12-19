#include <stdio.h>
extern long add_two(long a, long b);

int main(void)
{
    printf("sum=%ld\n", add_two(20,222));
    return 0;
}