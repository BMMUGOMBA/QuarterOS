.text 

.global asm_add
asm_add:
    movq %rdi, %rax
    addq %rsi, %rax
    ret 

.global asm_subtract
asm_subtract:
    movq %rdi, %rax
    subq %rsi, %rax
    ret

.global asm_multiply
asm_multiply:
    movq %rdi, %rax
    imulq %rsi, %rax
    ret

.global asm_divide
asm_divide:
    movq %rdi, %rax
    cqto
    idivq %rsi
    ret

.global asm_remainder
asm_remainder:
    movq %rdi, %rax
    cqto
    idivq %rsi
    movq %rdx, %rax
    ret

.section .note.GNU-stack,"",@progbits