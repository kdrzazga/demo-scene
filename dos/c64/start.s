.code16gcc
.text
.globl start
start:
    cli
    movw %cs, %ax
    movw %ax, %ds
    movw %ax, %es
    movw %ax, %ss
    movl $0xFFF0, %esp
    movw $0xA000, %ax
    movw %ax, %fs
    movw $0x2000, %ax
    movw %ax, %gs
    sti
    cld
    movw $__bss_start, %di
    movw $__bss_end, %cx
    subw %di, %cx
    xorb %al, %al
    rep stosb
    calll _c64_main
halt_forever:
    hlt
    jmp halt_forever

.globl _setjmp
_setjmp:
    movl 4(%esp), %eax
    movl %ebx, (%eax)
    movl %esi, 4(%eax)
    movl %edi, 8(%eax)
    movl %ebp, 12(%eax)
    leal 4(%esp), %ecx
    movl %ecx, 16(%eax)
    movl (%esp), %ecx
    movl %ecx, 20(%eax)
    xorl %eax, %eax
    retl

.globl _longjmp
_longjmp:
    movl 4(%esp), %edx
    movl 8(%esp), %eax
    movl (%edx), %ebx
    movl 4(%edx), %esi
    movl 8(%edx), %edi
    movl 12(%edx), %ebp
    movl 16(%edx), %esp
    pushl 20(%edx)
    retl
