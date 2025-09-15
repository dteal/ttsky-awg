<!---

This file is used to generate your project datasheet. Please fill in the information below and delete any unused
sections.

You can also include images in this folder and reference them in the markdown. Each image must be less than
512 kb in size, and the combined size of all images must be less than 1 MB.
-->

## How it works

This projects implements a simple streaming arbitrary waveform generator. An external microcontroller loads in wave shape data over SPI, and this is continually streamed to the chip output pins, where they can drive an external R-2R DAC or similar.

## How to test

Begin by constantly toggling clk at a sufficiently high value (this is required for SPI to work). Next, use the sclk and mosi inputs to feed in waveform data equal to the number of time points (8) times the number of output pins. Once data is loaded, raise the load pin to make the data active, and hold enable high to start output. The provided data should now be shown sequentially on output pins. Finally, optionally toggle the frequency pins to divide the clock signal.

## External hardware

By itself, this circuit merely toggles its output pins. To create a single analog waveform, some sort of DAC circuitry needs to be attached to the output: an R-2R ladder, a monotonic string / thermometer-coded DAC, or similar.

