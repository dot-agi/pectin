/* Host check of LSE encodings used by the Cortex-A72 emulator. */
#include <assert.h>
#include <stdint.h>
#include <stdio.h>

static int lse_instruction(uint32_t w) {
    if ((w & 0x3f208c00u) == 0x38200000u) return 1;
    if ((w & 0x3f20fc00u) == 0x38208000u) return 1;
    if ((w & 0x3fa07c00u) == 0x08a07c00u) return 1;
    if ((w & 0xbfa07c00u) == 0x08207c00u) return 1;
    if ((w & 0x3ffffc00u) == 0x38bfc000u) return 1;
    return 0;
}

int main(void) {
    assert(lse_instruction(0xf8200000u)); /* LDADD X */
    assert(lse_instruction(0xb8200000u)); /* LDADD W */
    assert(lse_instruction(0xf8208000u)); /* SWP X */
    assert(lse_instruction(0xc8a07c00u)); /* CAS X */
    assert(lse_instruction(0x48207c00u)); /* CASP */
    assert(lse_instruction(0xb8bfc000u)); /* LDAPR W */
    assert(!lse_instruction(0xd503201fu)); /* NOP */
    assert(!lse_instruction(0xf9400000u)); /* LDR X */
    puts("PASS LSE decode");
    return 0;
}
