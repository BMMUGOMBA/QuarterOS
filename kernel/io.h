#ifndef IO_H //prevent duplicate declerations when declared twice
#define IO_H //set the include guard
#include <stdint.h> // free standing fixed-width integer definitions
static inline void out8(uint16_t port, uint8_t value){
    __asm__ volatile("outb %0,%1" :: "a"(value), "Nd"(port)); //AL supplies data DX or intemediate selects port
}
static inline uint8_t in8(uint16_t port) {
    uint8_t value;
    __asm__ volatile("inb %1,%0" : "=a"(value) : "Nd"(port));
    return value;
}

static inline uint16_t in16(uint16_t port) {
    uint16_t value;
    __asm__ volatile("inw %1,%0" : "=a"(value) : "Nd"(port));
    return value;
}
static inline void io_wait(void) {
    out8(0x80, 0);
}
#endif