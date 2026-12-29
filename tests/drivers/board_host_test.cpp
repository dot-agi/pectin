#include "../../platform/board.hpp"

#include <cassert>
#include <cstdio>

int main() {
    using namespace pectin::board;
    static_assert(soc_from_midr(0x410fd083) == Soc::bcm2711);
    static_assert(soc_from_midr(0x414fd0b1) == Soc::bcm2712);
    static_assert(map_for(Soc::bcm2711).gicd == 0xff841000ULL);
    static_assert(map_for(Soc::bcm2711).gicc == 0xff842000ULL);
    static_assert(map_for(Soc::bcm2711).mailbox == 0xfe00b880ULL);
    static_assert(map_for(Soc::bcm2711).uart_debug == 0xfe201000ULL);
    static_assert(map_for(Soc::bcm2711).sdhci == 0xfe340000ULL);
    static_assert(map_for(Soc::bcm2711).genet == 0xfd580000ULL);
    static_assert(map_for(Soc::bcm2711).v3d == 0xfec00000ULL);
    static_assert(map_for(Soc::bcm2712).gicd == 0x107fff9000ULL);
    static_assert(map_for(Soc::bcm2712).mailbox == 0x107c013880ULL);
    static_assert(bcm2711_dma(0x06000000ULL) == 0xc6000000ULL);
    static_assert(kBcm2711.pcie == 0xfd500000ULL);
    std::puts("PASS Pi 4B / BCM2711 board map");
}
