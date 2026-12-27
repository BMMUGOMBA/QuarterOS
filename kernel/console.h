#ifndef CONSOLE_H
#define CONSOLE_H
#include <stdint.h>

void putc(char c);
void puts(const char *s);
void hex(uint64_t n);
void panic(const char *s) __attribute__((noreturn));
int equal(const char *a, const char *b);
void console_init(void);

#endif