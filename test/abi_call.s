@ int abi_call(float *matrix, float *sv, float *eps, uint32_t core[8], uint64_t simd[8])
@
@ Calls `routine` with the values of `core` in r4-r11 and of `simd` in d8-d15,
@ then writes back what those registers hold on return. The AAPCS requires a
@ function to preserve them. The registers of the caller are preserved anyway.

    .syntax unified
    .arch armv7-a
    .fpu neon-vfpv3
    .arm
    .text
    .global abi_call
    .type abi_call, %function
abi_call:
    push    {r4-r12, lr}            @ 40 bytes
    vpush   {d8-d15}                @ 64 bytes
    ldr     r12, [sp, #104]         @ fifth argument: simd
    push    {r3, r12}
    ldm     r3, {r4-r11}
    vldm    r12, {d8-d15}
    bl      routine
    pop     {r3, r12}
    stm     r3, {r4-r11}
    vstm    r12, {d8-d15}
    vpop    {d8-d15}
    pop     {r4-r12, pc}

    .section .note.GNU-stack,"",%progbits
