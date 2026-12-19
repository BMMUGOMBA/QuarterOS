.text
.global add_two

add_two:
    lea (%rdi,%rsi), %rax
    ret 

.section .note.GNU-stack,"",@progbits