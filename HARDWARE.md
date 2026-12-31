# Hardware and datasheets

What is inside the WP60 (EEA, 8 GB), and what documentation is public. The part
names come from the running phone and from Oukitel's V14 device tree and drivers,
not from opening the phone.

**Confirmed** = the running phone reported the part or its driver was in use.
**Listed** = only named in Oukitel's software, so it may be a second source or
not fitted.

## Chips with a public datasheet

| Part | What | Status | Datasheet |
|---|---|---|---|
| Awinic AW36515 (I2C 0x63) | torch, photo flash and night vision lamp | confirmed, device ID 0x02 | [V1.5](https://doc.awinic.com/doc/202305/73c9b803-aa49-4075-9e3c-8e348aba53d1.pdf) |
| MEMSIC MMC5603 | compass | confirmed | [MMC5603NJ rev B](https://www.espruino.com/files/MMC5603NJ.pdf) (copy on a third-party site) |
| Richtek RT4831A | screen backlight and bias | listed; its driver is loaded | [DS4831A-05](https://www.richtek.com/assets/product_file/RT4831A/DS4831A-05.pdf) |
| Richtek RT6160 | buck-boost supply | listed; exact version (A to D) unknown | [RT6160A, DS6160A-05](https://www.richtek.com/assets/product_file/RT6160A/DS6160A-05.pdf) |

## Chips without a public datasheet that we could find

| Part | What | Status | Notes |
|---|---|---|---|
| MediaTek MT6855 | processor, PowerVR BXM-8-256 graphics | confirmed | sold as Dimensity 7020 / 930; [product page](https://www.mediatek.com/products/smartphones/mediatek-dimensity-7020) |
| MediaTek MT6375 | charging, battery gauge, USB-C | confirmed | |
| MediaTek MT6363, MT6369 | power supplies; MT6369 also audio | listed | |
| MediaTek MT6631 | FM radio, part of the Wi-Fi/Bluetooth/GPS side | confirmed (chip ID 0x6631) | |
| Samsung S5KHM6 (S5KHM6S) | main camera, 108 MP | confirmed | 1/1.67", 0.64 um pixels; [TechInsights](https://www.techinsights.com/ja/node/37500) |
| GalaxyCore GC32E1 | 32 MP camera | listed | 1/3.1", 0.70 um pixels; [TechInsights](https://www.techinsights.com/ja/node/54936) |
| GalaxyCore GC02M1 | 2 MP camera | listed | |
| Novatek NT36528A | screen and touch, 720x1560, 120 Hz LCD | confirmed | touch driver `NVT-ts-spi` |
| TDK InvenSense ICM-4N607 | accelerometer and gyroscope | confirmed | |
| Sensortek STK3A5x | light and proximity sensor | confirmed | exact version unknown |
| Awinic AW883xx (I2C 0x34) | speaker amplifier | listed; Awinic's audio code runs | exact version unknown |
| Richtek RT5512 (I2C 0x5c) | speaker amplifier | listed | probably a second source for the Awinic part |
| SLM `slmnfc` (I2C 0x28) | NFC | listed | NFC is not tested yet |
| FocalTech | fingerprint sensor | confirmed | exact version unknown |

## AW36515: lamp channels and limits

LED1 is the white torch and photo flash. LED2 is the night vision lamp
(`/proc/xunhu_led`).

| Register | What | Value on this phone |
|---|---|---|
| 0x01 | enable; 0x09 = LED1 on, torch mode | 0x00 when off |
| 0x03 | LED1 flash, 3.91 mA + 7.83 mA per step, up to 2 A | set by the driver, highest step 0x5d (about 730 mA) |
| 0x05 | LED1 torch, 0.98 mA + 1.96 mA per step, up to 500 mA | 0x4d (152 mA) stock; 0xb2 (350 mA) with *Brighter torch* |
| 0x06 | LED2 torch, same scale | 0x7f (250 mA), the chip's own default; the driver never sets it |
| 0x0a, 0x0b | fault flags | 0x00 in all our tests |

These are the limits of the chip. The LEDs themselves are unknown parts, so their
rating is not known. Do not look into the night vision lamp: if it is infrared,
you cannot see how bright it is.
