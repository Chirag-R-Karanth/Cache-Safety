/* Fixed RV32I diagnostic workload. All data are synthetic and local. */
.section .text
.globl _start
_start:
    addi t0, zero, 0x100
    lw   t1, 0(t0)       /* cold read of scrubbed data */
    addi t1, t1, 0x19
    sw   t1, 0(t0)       /* cache hit and write-through */
    addi t2, zero, 0x23
    sb   t2, 1(t0)       /* byte lane update */
    lw   t3, 0(t0)       /* warm read: 0x2319 */
    addi t4, zero, 8
loop:
    lw   t5, 0(t0)
    add  t3, t3, t5
    addi t4, t4, -1
    bne  t4, zero, loop
    lw   t6, 16(t0)      /* another cold line */
    add  t3, t3, t6
    sw   t3, -4(t0)      /* publish computed result at 0xfc */
done:
    jal  zero, done
