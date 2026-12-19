.code64 # This file must be entered after the loader enables long mode.
.text # Link at 0x10000, exactly like the eventual kernel.
.global _start # Flat image entry point.
_start: # If this code runs, the far jump into long mode succeeded.
    mov $0xb8000,%rdi # Identity-mapped VGA text buffer.
    lea msg(%rip),%rsi # RIP-relative address of the message.
    mov $0x07,%ah # Gray-on-black VGA color attribute.
next: # Loop through message bytes.
    lodsb # Load one ASCII byte into AL and advance RSI.
    test %al,%al # Check for NUL terminator.
    jz stop # Stop when all characters have been printed.
    stosw # Write AX (attribute and character) into the next VGA cell.
    jmp next # Continue printing.
stop: # No IDT installed, so do not enable interrupts.
    cli # Mask interrupts.
    hlt # Halt until reset or nonmaskable event.
    jmp stop # Remain halted.
msg: .asciz "QuarterOS: 64-bit assembly reached" # Visible week-three checkpoint.
