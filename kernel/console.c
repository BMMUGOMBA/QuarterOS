#include "console.h" // Use the same declarations as the callers.
#include "io.h" // Access UART ports using privileged instructions.
static volatile uint16_t *const vga = (void *)0xb8000; // Identity-mapped VGA text buffer.
static unsigned pos; // Track the next cell, initially zero in BSS.
void console_init(void) { // Set up the legacy PC text console and COM1 UART.
    out8(0x3f9, 0); // Disable UART interrupts; use polling.
    out8(0x3fb, 0x80); // Enable divisor latch access.
    out8(0x3f8, 1); // Set divisor low byte to 1 (115200 baud).
    out8(0x3f9, 0); // Set divisor high byte to zero.
    out8(0x3fb, 3); // Configure 8 data bits, no parity, one stop bit.
    out8(0x3fa, 0xc7); // Enable and clear UART FIFOs.
    out8(0x3fc, 3); // Assert DTR and RTS modem-control outputs.
    for (unsigned i=0; i<2000; ++i) vga[i]=0x0720; // Fill 80x25 cells with spaces.
    pos=0; // Reset software cursor to the first cell.
} // Initialization complete.
static void serial(char c) { // Send one byte with a bounded wait.
    for (unsigned i=0; i<100000; ++i) { // Avoid hanging if a UART is missing.
        if (in8(0x3fd)&0x20) { out8(0x3f8,c); return; } // THR empty means ready to transmit.
    } // Drop the character if the timeout expires.
} // End of serial helper.
void putc(char c) { // Mirror text to the VGA screen and serial log.
    if (c=='\n') serial('\r'); // Serial terminals expect CR before LF.
    serial(c); // Write the requested character to UART.
    if (c=='\n') pos=(pos/80+1)*80; // Move to start of the next VGA row.
    else if (c=='\b') { if(pos) vga[--pos]=0x0720; } // Erase the preceding cell if possible.
    else vga[pos++]=0x0700|(uint8_t)c; // Combine color attribute and ASCII character.
    if (pos>=2000) { // Scroll when the cursor passes the last row.
        for (unsigned i=0;i<1920;++i) vga[i]=vga[i+80]; // Copy each lower row upward.
        for (unsigned i=1920;i<2000;++i) vga[i]=0x0720; // Clear the final row.
        pos=1920; // Resume writing at the bottom row.
    } // Scrolling keeps every write within the mapped buffer.
} // End of putc.
void puts(const char *s) { while(*s) putc(*s++); } // Emit bytes until the NUL terminator.
void hex(uint64_t n) { // Print a full-width hexadecimal number.
    puts("0x"); // Identify the number base.
    for (int i=60;i>=0;i-=4) putc("0123456789abcdef"[(n>>i)&15]); // Extract each four-bit digit.
} // End of number formatting.
int equal(const char *a, const char *b) { // A small alternative to strcmp for equality.
    while (*a && *a==*b) { ++a; ++b; } // Advance while both characters agree and are nonzero.
    return *a==*b; // Equal only if both ended together or match at the stop point.
} // End of string comparison.
void panic(const char *s) { // Report a fatal kernel invariant violation.
    __asm__ volatile("cli" ::: "memory"); // Prevent maskable interrupts from interfering.
    puts("\nPANIC: "); puts(s); puts("\n"); // Show the reason on both output devices.
    for (;;) __asm__ volatile("hlt"); // Halt permanently instead of continuing unsafely.
} // Function never returns.
