.code16 #BISO Enters a 16-bit execution environment.
.section .text # The boot instructions and signature occupy one sector.
.global _start # Export the linker entry symbol.
_start:
    ljmp $0, $normalized #N Normalise CS:IP to segement zero.
normalized: # now addreses are being interpreted relative to segment zero.
    cli #Disable maskable interrupts while changing the stack.
    xor %ax, %ax #AX = 0 conventient segment value.
    mov %ax, %ds # address data using segemnt zero.
    mov %ax, %ss # make the segment zero too.
    mov $0x7c00, %sp #grow the stack downward below the boot sector.
    sti # permits the BIOS hardware interrupts again.
    cld # string instructions move forward.
    mov $message, %si #SI points to the first byte of message.
next: #start a loop over the null-terminated string.
    lodsb # load DS:SI into AL and increment SI.
    test %al, %al #Check whether AL is zero, the string terminator.
    jz stop # Exix the print loop when terminator is reached
    mov $0x0e, %ah #BIOS Video teletype function
    mov $0x0007, %bx #select page zero and conventionaal text attribue
    int $0x10 # ask the bios to display character in AL 
    jmp next # Process the next character
stop: # Enter a permanent idle state
    cli # prevent an IRQ from restarting normal execution
    hlt # stop the cpu until a non maskeable event or reset
    jmp stop # repeat the half if execution resumes
message: .asciz "QuarterOS: BIOS says hello" #Zero -terminated ASCII bytes
.org 510 # pad to the boot signature position
.word 0xaa55 # little-endian bytes 55 AA identfy a BIOS boot sector
