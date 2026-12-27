# Discrete VHDL

This repository contains VHDL entities for some classic discrete CMOS logic and SRAM chips.

## Project Structure

| Directory | Description |
| --- | --- |
| [`src/logic/`](src/logic/) | Models of 74-series logic chips, one file per chip. |
| [`src/eeprom/`](src/eeprom/) | Models of EEPROM chips, one file per chip. |
| [`src/pld/`](src/pld/) | Models of programmable logic devices, one file per chip. |
| [`src/sram/`](src/sram/) | Models of SRAM chips, one file per chip. |
| [`test/`](test/) | Test benches, named after the chip they test. |

The code requires VHDL-2008.
