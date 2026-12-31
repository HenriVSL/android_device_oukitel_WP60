# Brighter torch

The stock torch is dim because the stock driver (`flashlights-aw3651x`) stops at
about 152 mA: its torch table has seven steps, the last one is code 77, and the
camera software uses that one. The chip (Awinic AW36515) has 256 torch steps of
1.96 mA, up to 500 mA, and starts up at code 127, about 250 mA.

The stock level stays the default. **Settings > System > Brighter torch**
(`app/`, TorchWP60) raises it to about 350 mA (code 0xb2), after a warning.

The driver writes its own value each time the torch goes on. So the camera service
publishes the torch state as `sys.camera.torch_on` (`patches/frameworks_av/`), and
`wp60-torch.rc` writes the higher level to the LED1 torch register (5) through the
driver's `reg` file right after, if `persist.sys.wp60.bright_torch` is 1.

- Tested on 2026-12-31 on one phone: 10 minutes at 250 mA and 4.5 minutes at
  350 mA, no chip faults, 32 C on a thermal camera during the 350 mA run. What the
  LEDs are rated for is not known.
- Not changed: the photo flash (register 3), the night vision lamp (LED2, register
  6), and the light a camera app keeps on while filming, which does not go through
  the torch call.
