# NexysVideo-HDMI

An HDMI/DVI **receiver (sink)** implemented in VHDL for the Digilent **Nexys Video** board (AMD/Xilinx Artix-7 XC7A200T). The design captures a TMDS video stream on the board's HDMI input, recovers the pixel clock, deserializes and aligns the three TMDS data channels, performs 10b/8b decoding and channel bonding, and outputs decoded RGB pixel data with sync signals. An I2C slave presents an EDID block to the source so that standard HDMI/DVI transmitters (PCs, media players) recognise the board as a valid monitor.

The repository is **source-controlled the clean way**: no Vivado project files are committed. Instead, a generated TCL script recreates the entire Vivado project — including all IP Integrator block designs — from the sources in this repo.

## Repository structure

```
.
├── recreate_project.tcl     # Regenerates the full Vivado project (BDs embedded as TCL procs)
├── src/hdl/                 # VHDL RTL sources
├── constraints/             # Master XDC for the Nexys Video board
├── tb/                      # VHDL testbenches
├── bd/                      # Standalone TCL exports of each block design (for diffing/reuse)
└── .gitignore               # Keeps Vivado build artifacts out of the repo
```

## Getting started

### Requirements

- **Vivado 2025.1** (the version the recreation script was generated with; nearby versions usually work but may prompt for IP upgrades)
- **Digilent Nexys Video board files** — install via *Tools → Vivado Store → Boards → Nexys Video* (or clone the [Digilent board files repo](https://github.com/Digilent/vivado-boards)). Without them the project falls back to the raw `xc7a200t` part and loses the board association.
- A Digilent Nexys Video board and an HDMI/DVI source for hardware testing

### Rebuild the project

```
git clone https://github.com/IFEOLUWA431/NexysVideo-HDMI.git
cd NexysVideo-HDMI
vivado -mode batch -source recreate_project.tcl
```

Or from the Vivado GUI: *Tools → Run Tcl Script… → recreate_project.tcl*.

This creates a fresh Vivado project (in a subdirectory) with all RTL, constraints, simulation sets, and the seven block designs rebuilt from their embedded TCL procedures. From there, run Synthesis → Implementation → Generate Bitstream as normal.

> The generated project directory is ignored by git — never commit it. If you change a block design or add sources, regenerate `recreate_project.tcl` with `write_project_tcl` before committing.

## Design overview

### RTL modules (`src/hdl/`)

| File | Role |
|---|---|
| `TOP.vhd` | Top level: wires the TMDS input path, clocking, decode pipeline, and debug ILAs together |
| `DVI_2_RGB.vhd` | DVI-to-RGB wrapper around the per-channel decode pipeline |
| `DVI_Constants.vhd` | Shared constants (control tokens, timing parameters) |
| `CLOCK_RECOVERY.vhd` | Recovers the pixel/serial clocks from the incoming TMDS clock channel |
| `TMDS_PERIOD_COUNTER.vhd` | Measures the incoming TMDS clock period (rate detection) |
| `RESET_SYNC.vhd` | Reset synchronisers for the multiple clock domains |
| `DESERIALIZER_1_TO_10.vhd` | 1:10 deserialization of each TMDS lane (ISERDES-based) |
| `ALIGNMENT.vhd` / `TMDS_ALIGN.vhd` | Bit/word alignment: finds the 10-bit symbol boundary per lane |
| `TMDS_CHANNEL_BONDING.vhd` | De-skews and bonds the three data channels to a common symbol boundary |
| `TMDS_10B_8B_DECODE.vhd` | TMDS 10b→8b decoding; separates video data from control periods |
| `DECODER.vhd` | Per-channel decode logic combining the above stages |
| `EDID_I2C.vhd` | I2C slave serving an EDID ROM over the HDMI DDC lines |

### Block designs (`bd/`)

Seven small IP Integrator designs, each exported as standalone TCL (they are also embedded inside `recreate_project.tcl`, so the `bd/` copies are for reference and diffing):

- `TMDS_Clock_Management` — Clocking Wizard (MMCM) deriving the serial/pixel clocks from the recovered TMDS clock
- `clk_wiz` — system clocking from the board's reference oscillator
- `ila_refclk`, `ila_pixelclk`, `ila_pixelclk1`, `ila_pixelclk2`, `ila_period_counter` — Integrated Logic Analyzers on the respective clock domains for on-hardware debugging via the Vivado Hardware Manager

### Constraints (`constraints/`)

`Nexys-Video-Master.xdc` — the Digilent master XDC for the Nexys Video, with the pins used by this design (HDMI RX TMDS pairs, DDC I2C, clocks, status LEDs) uncommented.

### Testbenches (`tb/`)

- `tb.vhd` — top-level behavioural simulation of the decode pipeline
- `tb_alignment.vhd` — focused testbench for the symbol-alignment logic

Run them from the recreated project via *Flow Navigator → Run Simulation*, or with `xsim` in batch mode.

## How the receive pipeline works

1. **Clock recovery** — the TMDS clock lane drives an MMCM (`TMDS_Clock_Management`) that generates the 5x serial clock (DDR) and the 1x pixel clock. `TMDS_PERIOD_COUNTER` measures the input rate so the design can react to resolution changes.
2. **Deserialization** — each of the three data lanes goes through an IDELAY + ISERDES chain (`DESERIALIZER_1_TO_10`) producing raw 10-bit words.
3. **Alignment** — `ALIGNMENT`/`TMDS_ALIGN` slide the bit boundary until valid TMDS control tokens are consistently detected during blanking.
4. **Channel bonding** — `TMDS_CHANNEL_BONDING` compensates lane-to-lane skew so all three channels present the same pixel simultaneously.
5. **Decode** — `TMDS_10B_8B_DECODE` converts symbols to 8-bit colour data and extracts HSYNC/VSYNC/DE from control periods, assembled per-lane by `DECODER` and wrapped by `DVI_2_RGB`.
6. **EDID** — `EDID_I2C` answers DDC reads at address 0x50 so the source detects a monitor and starts transmitting.

The ILA cores let you observe alignment status, period counter values, and decoded data live on hardware.

## Regenerating the TCL after changes

After modifying the project (sources, settings, or block designs), open the project and run in the Tcl Console:

```tcl
write_project_tcl -force -paths_relative_to <repo_root> <repo_root>/recreate_project.tcl
```

and, per changed block design:

```tcl
open_bd_design [get_files <name>.bd]
write_bd_tcl -force <repo_root>/bd/<name>.tcl
```

Then commit the updated TCL together with any changed sources.

## Acknowledgements

- Digilent — Nexys Video board and master XDC
- The TMDS receive architecture follows the approach of AMD/Xilinx application note **XAPP460** and Digilent's `dvi2rgb` IP as general references

## License

No license file yet — all rights reserved by default. Open an issue if you'd like to reuse this work.
