.code16 # Stage two starts in the real-mode environment.
.section .text # Link the loader at physical 0x8000.
.global _start # Export entry point for the flat binary.
_start: # DL still contains the BIOS drive number.
    xor %ax, %ax # Prepare a zero segment value.
    mov %ax, %ds # Use absolute low-memory addresses.
    mov %ax, %es # BIOS E820 writes into ES:DI.
    mov %dl, drive # Save drive before other BIOS calls.
    mov $packet, %si # Locate the EDD read packet.
    mov $0x42, %ah # BIOS extended disk read service.
    int $0x13 # Read 64 sectors at LBA 5 to 0x10000.
    jc fail # Do not execute an incomplete kernel.
    xor %ax, %ax # Re-establish zero segments after BIOS.
    mov %ax, %ds # Data addresses are physical low addresses.
    mov %ax, %es # Destination for memory-map records.
    movw $0, 0x500 # Store the number of accepted E820 records here.
    mov $0x508, %di # First memory-map entry; records are 24 bytes.
    xor %ebx, %ebx # Initial continuation token is zero.
map_next: # Ask BIOS for the next physical memory region.
    movl $1, %es:20(%di) # Initialize extended attributes for a 24-byte record.
    mov $0xe820, %eax # E820 system memory-map function.
    mov $0x534d4150, %edx # SMAP signature required by BIOS.
    mov $24, %ecx # Request up to 24 bytes per record.
    int $0x15 # BIOS fills the current region descriptor.
    jc map_done # Carry means no more records or unsupported service.
    cmp $0x534d4150, %eax # Check returned SMAP signature.
    jne map_done # Reject an incompatible response.
    cmp $20, %ecx # Base, length and type need at least 20 bytes.
    jb map_done # Do not consume a short descriptor.
    incw 0x500 # Count the accepted descriptor.
    add $24, %di # Advance to the next fixed-size record.
    cmpw $32, 0x500 # Cap the array before writing past 0x808.
    jae fail # Refuse a potentially truncated map.
    test %ebx, %ebx # Zero continuation token means end of map.
    jnz map_next # Otherwise request another entry.
map_done: # BIOS calls are complete before entering protected mode.
    cmpw $0, 0x500 # A usable memory map is required by later lessons.
    je fail # Stop if E820 provided no entries.
    mov $3, %ax # BIOS video mode 3: 80x25 color text.
    int $0x10 # Select the video mode before BIOS services become unavailable.
    xor %ax,%ax # Restore the low-memory data segment after BIOS.
    mov %ax,%ds # Keep the GDTR operand accessible.
    cli # Disable maskable interrupts during CPU mode transitions.
    in $0x92, %al # Read the fast A20 control port on the PC model.
    or $2, %al # Set A20 enable so addresses above 1 MiB do not wrap.
    and $0xfe, %al # Keep the fast-reset bit clear.
    out %al, $0x92 # Write back the updated A20 control byte.
    mov $0x80000000, %eax # Query maximum extended CPUID leaf.
    cpuid # Return highest supported extended leaf in EAX.
    cmp $0x80000001, %eax # Need the extended feature leaf.
    jb fail # Reject an unsupported processor.
    mov $0x80000001, %eax # Query extended CPU features.
    cpuid # EDX contains the long-mode capability bit.
    test $(1<<29), %edx # Check long-mode capability.
    jz fail # Stop if this CPU is not x86-64.
    lgdt gdtr # Load the temporary global descriptor table.
    mov %cr0, %eax # Read control register zero.
    or $1, %eax # Set PE to activate protected mode.
    mov %eax, %cr0 # Commit the protected-mode transition.
    ljmpl $0x08, $protected # Reload CS with the 32-bit code descriptor.
fail: # Error path while still in real mode.
    mov $0x0e4c, %ax # BIOS teletype prints L for loader error.
    mov $7, %bx # Video page zero.
    int $0x10 # Display the failure marker.
stop: # Never run an invalid kernel.
    cli # Mask interrupts.
    hlt # Halt the processor.
    jmp stop # Remain halted.
.code32 # Assemble the protected-mode instructions as 32-bit code.
protected: # CS selects the flat 32-bit code segment.
    mov $0x10, %ax # Flat kernel data selector.
    mov %ax, %ds # Load DS for flat data access.
    mov %ax, %es # Load ES for string stores.
    mov %ax, %ss # Load SS for the protected-mode stack.
    mov $0x90000, %esp # Place stack below the conventional-memory ceiling.
    cld # Ensure REP STOSL advances upward.
    xor %eax, %eax # Zero value for page-table initialization.
    mov $0x1000, %edi # Four page-table pages start at physical 0x1000.
    mov $(4*4096/4), %ecx # Number of 32-bit words across four pages.
    rep stosl # Clear PML4, PDPT, PD and PT before populating entries.
    movl $0x2007, 0x1000 # PML4[0] points to PDPT, present/writable/user traversal.
    movl $0x3007, 0x2000 # PDPT[0] points to the page directory.
    movl $0x4007, 0x3000 # PD[0] points to a 4 KiB page table.
    xor %ecx, %ecx # Start with page index zero.
page_loop: # Fill 512 entries, covering the first 2 MiB identity-mapped.
    mov %ecx, %eax # Copy the page index.
    shl $12, %eax # Convert index to a physical 4 KiB page base.
    or $3, %eax # Present and writable; leaf defaults to supervisor-only.
    mov %eax, 0x4000(,%ecx,8) # Write low half of each 64-bit page-table entry.
    inc %ecx # Advance to the next entry.
    cmp $512, %ecx # A page table contains 512 entries.
    jne page_loop # Continue until all 2 MiB are mapped.
    movl $0x70007, 0x4380 # User code page starts writable for copying; kernel seals it later.
    movl $0x71007, 0x4388 # User stack page at 0x71000: present, user, writable.
    mov %cr4, %eax # Read the fourth control register.
    or $(1<<5), %eax # Set PAE, required for long-mode paging.
    mov %eax, %cr4 # Enable physical address extensions.
    mov $0x1000, %eax # Physical address of the PML4.
    mov %eax, %cr3 # Select this paging hierarchy.
    mov $0xc0000080, %ecx # IA32_EFER model-specific register identifier.
    rdmsr # Read EFER into EDX:EAX.
    or $(1<<8), %eax # Set LME, the long-mode enable bit.
    wrmsr # Write the modified EFER value back.
    mov %cr0, %eax # Read current control register zero.
    or $0x80010000, %eax # Set PG and WP: paging and supervisor write protection.
    mov %eax, %cr0 # Activate paging and long-mode operation.
    ljmp $0x18, $long_entry # Load 64-bit CS and begin 64-bit instructions.
.code64 # Assemble the following instructions for 64-bit mode.
long_entry: # The CPU now executes 64-bit code.
    mov $0x10, %ax # Use the flat kernel data descriptor.
    mov %ax, %ds # Set data selector.
    mov %ax, %es # Set extra selector.
    mov %ax, %ss # Set stack selector.
    mov $0x90000, %rsp # Initialize a 16-byte-aligned kernel stack.
    mov $0x10000, %rax # Fixed entry address of the loaded flat kernel.
    jmp *%rax # Transfer control to the assembly kernel entry.
.balign 8 # Keep descriptors naturally aligned.
gdt: # Temporary global descriptor table.
    .quad 0 # Selector zero: required null descriptor.
    .quad 0x00cf9a000000ffff # Selector 0x08: ring-0 32-bit code.
    .quad 0x00cf92000000ffff # Selector 0x10: ring-0 data.
    .quad 0x00af9a000000ffff # Selector 0x18: ring-0 64-bit code (L=1,D=0).
gdt_end: # Label immediately after the final descriptor.
gdtr: # Real-mode LGDT operand.
    .word gdt_end-gdt-1 # Descriptor-table size minus one.
    .long gdt # Physical address of the table.
.balign 4 # Align the disk packet.
packet: # EDD packet for the flat kernel.
    .byte 16,0 # Packet length and reserved byte.
    .word 64 # Read 32 KiB; the build rejects larger kernels.
    .word 0,0x1000 # Destination segment 0x1000, offset zero.
    .quad 5 # Kernel begins at LBA 5 after the loader.
drive: .byte 0 # Saved BIOS drive number.
