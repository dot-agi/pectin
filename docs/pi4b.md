# Raspberry Pi 4B target

Pectin can prepare a universal drive that a Pi 4B firmware can load. The Pi 5, Compute Module 5 and Pi 500+ path stays the default. A Pi 4B has not been booted from this tree: the board was not attached to the machine that made these changes.

## What the Pi 4B needs

| Item | Pi 5 family | Pi 4B |
| --- | --- | --- |
| Firmware | EEPROM loads `kernel_2712.img` | EEPROM loads `start4.elf`, then `kernel8.img` |
| Chip | BCM2712, Cortex-A76, VideoCore VII | BCM2711, Cortex-A72, VideoCore VI |
| USB, Ethernet, GPIO | RP1 | VL805 xHCI on PCIe, GENET, BCM2835 GPIO |
| microSD | BCM2712 SDHCI | EMMC2 at `0xfe340000` |
| Mailbox, GIC, UART | `0x10_7c00_0000` window | `0xfe00b880`, GIC `0xff841000`, UART0 `0xfe201000` |

`config.txt` `[pi4]` keeps the shared `kernel=` line from starting the 2712-only name alone. The packer writes the same image as `kernel8.img`.

## What this port changes

- Stage 1 and EL2 pick the BCM2711 map from MIDR when the CPU is a Cortex-A72.
- Stage 1 rewrites the packed device tree for Pi 4 GIC, UART, timer, mailbox and EMMC2 addresses, and EMMC2 interrupt SPI 126.
- EL2, the guest UART log, the watchdog and the mailbox use the BCM2711 addresses on Cortex-A72.
- Stage 1 programs the BCM2711 counter prescaler toward 24 MHz and checks it against the system timer. A miss restores the 54 MHz counter.
- Board identity publishes **Raspberry Pi 4 Model B**.
- The installer downloads the pinned Pi 4 device tree, `start4.elf` and `fixup4.dat`. Those files are Raspberry Pi firmware, not Apple software. The same kernel image is written as `kernel8.img`.
- The EL1 shim calls a Cortex-A72 LSE/LDAPR emulator. That path is linked, not hardware-tested.
- Pi 5 family boot files and the Pi 5 MMIO path stay in place.

## What still blocks a real boot

These need a Pi 4B, a local macOS 26B131 kernelcache, or both. This checkout does not download Apple images.

1. **Kernel translation hash.** A full image is produced only from a user-supplied 26B131 vma2 kernelcache. Without that input the packer cannot run.
2. **LSE and LDAPR.** The emulator is linked beside the shim. Early XNU boot on A72 is unverified.
3. **24 MHz timebase.** Stage 1 attempts the prescaler. Whether Pi 4 firmware leaves `CNTFRQ_EL0` writable, and whether Swift sleeps then work, is unverified on hardware.
4. **VideoCore VI / V3D 4.2.** The Metal plug-in and `v3d71_hw.cpp` speak V3D 7.1. The Pi 4 path refuses that bring-up and leaves the firmware framebuffer.
5. **Native HDMI.** Pi 5 HVS6 / HDMI KMS is not the BCM2711 HVS5 block.
6. **USB.** Apple USB is wired to RP1 xHCI. Pi 4 USB is VL805 after BCM2711 PCIe link training. That host is not finished.
7. **Ethernet.** RP1 Cadence GEM is not used. GENET at `0xfd580000` can reuse the board MAC path and does not move packets.
8. **microSD.** The driver maps EMMC2, uses GIC SPI 126, and skips Pi 5 AON rails. Card-detect GPIO and the BCM2711 DMA alias are unfinished, so root from the built-in slot is not proven.
9. **Wi-Fi, Bluetooth, GPIO, HEVC, camera, fan, RTC, power button.** Those Pi 5 drivers talk to RP1, BCM2712 SDIO or VideoCore VII blocks the Pi 4B does not have.
10. **1 GB boards.** The packed layout starts at `PHYS_BASE` above 1 GiB. Use a 2 GB or larger Pi 4B.

Until those are finished on hardware, treat Pi 4B as an install and bring-up target, not a supported desktop.
