.code16 # The first-stage loader begins in 16-bit real mode.
.section .text # Link this section at physical address 0x7c00.
.global _start # Entry symbol used by the linker.
_start: # Entry from BIOS.
    ljmp $0, $entry # Normalize CS before using absolute data labels.
entry: # Establish the segment and stack contract.
    cli # Stack changes must not be interrupted.
    xor %ax, %ax # Set AX to zero.
    mov %ax, %ds # DS = 0 for the packet and message.
    mov %ax, %es # ES = 0 for consistency.
    mov %ax, %ss # SS = 0 for the boot stack.
    mov $0x7c00, %sp # Stack lies below the sector.
    sti # BIOS services may require interrupts.
    cld # Clear the direction flag for string operations.
    mov %dl, drive # Preserve the BIOS boot-drive identifier.
    mov $0x55aa, %bx # EDD installation-check input signature.
    mov $0x41, %ah # Select INT 13h extension installation check.
    int $0x13 # Query BIOS for extended disk services.
    jc fail # Carry means the service is unavailable.
    cmp $0xaa55, %bx # BIOS must return the inverted signature.
    jne fail # Stop if the signature is wrong.
    test $1, %cx # Bit zero indicates extended disk access support.
    jz fail # Require LBA reads rather than implementing CHS.
    mov drive, %dl # Restore the original boot-drive number.
    mov $packet, %si # DS:SI addresses the disk address packet.
    mov $0x42, %ah # Select extended read.
    int $0x13 # Read four loader sectors beginning at LBA 1.
    jc fail # A failed read must never jump into uninitialized RAM.
    mov drive, %dl # Pass the boot-drive number to stage two.
    ljmp $0, $0x8000 # Transfer control to the loaded second stage.
fail: # A minimal visible diagnostic for BIOS errors.
    mov $0x0e45, %ax # AH = teletype, AL = ASCII E.
    mov $7, %bx # Select video page zero.
    int $0x10 # Display E on the VGA console.
halt: # Fail closed instead of continuing with invalid data.
    cli # Disable maskable interrupts.
    hlt # Stop until reset or a nonmaskable event.
    jmp halt # Repeat if resumed.
.balign 4 # Align the packet for BIOS implementations that require alignment.
packet: # 16-byte EDD disk address packet.
    .byte 16, 0 # Packet length and reserved byte.
    .word 4 # Number of 512-byte sectors to read.
    .word 0x8000, 0 # Buffer offset and segment, physical 0x8000.
    .quad 1 # Starting logical block address (LBA).
drive: .byte 0 # Storage for BIOS-provided DL.
.org 510 # Pad the boot sector.
.word 0xaa55 # BIOS signature at offsets 510 and 511.
