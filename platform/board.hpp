#pragma once

#include <stdint.h>

// Shared BCM2711 (Pi 4B) and BCM2712 (Pi 5 family) map. Detect the SoC from
// MIDR_EL1 so early boot can pick MMIO before the VideoCore mailbox is up.
// Addresses are ARM physical. VideoCore VI / BCM2711 facts come from
// raspberrypi/linux bcm2711.dtsi (GIC at 0xff841000, mailbox at 0xfe00b880).

namespace pectin::board {

enum class Soc : uint32_t { unknown = 0, bcm2711 = 2711, bcm2712 = 2712 };

constexpr uint32_t kMidrPartA72 = 0xd08u;
constexpr uint32_t kMidrPartA76 = 0xd0bu;

constexpr Soc soc_from_midr(uint64_t midr) noexcept {
    switch ((midr >> 4) & 0xfffu) {
    case kMidrPartA72: return Soc::bcm2711;
    case kMidrPartA76: return Soc::bcm2712;
    default: return Soc::unknown;
    }
}

inline uint64_t read_midr() noexcept {
    uint64_t midr = 0;
    __asm__ volatile("mrs %0, midr_el1" : "=r"(midr));
    return midr;
}

inline Soc current_soc() noexcept { return soc_from_midr(read_midr()); }
inline bool bcm2711() noexcept { return current_soc() == Soc::bcm2711; }
inline bool bcm2712() noexcept { return current_soc() == Soc::bcm2712; }

// Cortex-A72 is ARMv8.0-A. macOS 27 and this tree's A76 objects use LSE.
inline bool lacks_lse() noexcept { return bcm2711(); }

struct Map {
    uint64_t gicd;
    uint64_t gicc;
    uint64_t mailbox;
    uint64_t uart_debug;
    uint64_t uart_header;
    uint64_t rng;
    uint64_t sys_timer;
    uint64_t sdhci;
    uint64_t genet;
    uint64_t pcie;
    uint64_t v3d;
    uint64_t gpio;
};

constexpr Map kBcm2712{
    0x107fff9000ULL, 0x107fffa000ULL, 0x107c013880ULL, 0x107d001000ULL,
    0x1c00030000ULL, 0x107d208000ULL, 0x107c003000ULL, 0x1000fff000ULL,
    0, 0x1000110000ULL, 0x1002000000ULL, 0,
};

// BCM2711: GIC from the ARM-local window at 0xff800000. GENET and PCIe sit
// in the 0xfd/0xfc peripheral range. There is no RP1.
constexpr Map kBcm2711{
    0xff841000ULL, 0xff842000ULL, 0xfe00b880ULL, 0xfe201000ULL,
    0xfe201000ULL, 0xfe104000ULL, 0xfe003000ULL, 0xfe340000ULL,
    0xfd580000ULL, 0xfd500000ULL, 0xfec00000ULL, 0xfe200000ULL,
};

constexpr Map map_for(Soc soc) noexcept {
    return soc == Soc::bcm2711 ? kBcm2711 : kBcm2712;
}

inline Map current_map() noexcept { return map_for(current_soc()); }

// Pi 4 DMA sees the first gigabyte through the 0xc0000000 alias.
constexpr uint64_t bcm2711_dma(uint64_t physical) noexcept {
    return physical < 0x40000000ULL ? (physical | 0xc0000000ULL) : physical;
}

} // namespace pectin::board
