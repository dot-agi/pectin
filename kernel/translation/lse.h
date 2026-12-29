#pragma once
#include <stdint.h>
#include "saved_state.h"

// Cortex-A72 (Pi 4B) has no FEAT_LSE. macOS 27 issues LDADD, SWP, CAS, CASP
// and LDAPR. The EL1 shim emulates those encodings with LDXR/STXR.
//
// Blocked without a 26B131 kernelcache on this Mac: the translated image hash
// in kernel/interfaces/26B131.json cannot be refreshed here, so this path is
// compiled into the shim and only runs when MIDR reports Cortex-A72.

int cpu_lacks_lse(void);
int lse_instruction(uint32_t instruction);
int emulate_el0_lse(arm_saved_state64_t *ss, uint32_t instruction);
int emulate_el1_lse(arm_saved_state64_t *ss, uint32_t instruction);
