# UART Transceiver with Even Parity — Verilog RTL

A UART (Universal Asynchronous Receiver/Transmitter) design implemented in Verilog HDL. The project contains a baud-rate tick generator, an even-parity generator, a serial transmitter, and a serial receiver controlled by finite-state machines (FSMs).

The design is configured for approximately **9600 baud** with an assumed **100 MHz system clock**. A simulation waveform and the synthesized RTL schematic are included in the project screenshots.

## Features

- UART-style asynchronous serial transmission and reception.
- Approximately 9600 baud operation from a 100 MHz input clock.
- 16× baud-rate timing tick used by the TX and RX logic.
- 8-bit input data with an additional even-parity bit.
- LSB-first transmission of the 9-bit data-plus-parity word.
- FSM-based transmitter and receiver.
- Asynchronous, active-high reset.
- Simulation waveform showing the transmitted line and received data.

## Architecture

The top-level module is `assembly_module`. It connects the following blocks:

| Module | Purpose |
|---|---|
| `baud_gen` | Generates a periodic timing tick used by the TX and RX blocks. |
| `parity` | Generates an even-parity bit and appends it to the 8-bit input word. |
| `tx_block` | Serializes and transmits the 9-bit data-plus-parity word. |
| `rx_block` | Samples the serial input and reconstructs a 9-bit received word. |
| `assembly_module` | Instantiates and connects the functional blocks. |

### Block-level data flow

```text
                 +----------------+
 tx_data[7:0] -->|     parity     |--> 9-bit data + parity
                 +----------------+             |
                                                v
 clock ------+   +----------------+       +-------------+
 reset ------+-->|    baud_gen    |------>|   tx_block  |----> tx_out
               | +----------------+       +-------------+
               |          |
               |        s_tick
               |          |
 rx_line ------+-------------------------->|   rx_block  |----> rx_data[8:0]
 reset ------------------------------------>|             |
                                            +-------------+
```

## UART frame format

The transmitter sends a start bit, nine payload bits (8 data bits plus one parity bit), and a stop bit.

| Field | Description |
|---|---|
| Start bit | Logic `0` |
| Data | 8-bit input, transmitted least-significant bit first |
| Parity | One even-parity bit |
| Stop bit | Logic `1` |

The parity bit is generated using the reduction-XOR operator:

```verilog
assign k = ^data;
assign tx_data = {k, data[7:0]};
```

This makes the XOR of all nine transmitted data/parity bits equal to zero, corresponding to even parity.

## Baud-rate timing

The baud generator uses a counter that counts from 0 through 650, producing one `s_tick` pulse every 651 system-clock cycles.

For a 100 MHz clock:

\[
f_{\text{s\_tick}} = \frac{100\,000\,000}{651}
\approx 153.61\,\text{kHz}
\]

The TX and RX blocks use 16 timing ticks per bit:

\[
\text{Baud rate} = \frac{f_{\text{s\_tick}}}{16}
\approx 9600.6\,\text{baud}
\]

This is approximately 9600 baud. The actual baud rate depends on the clock frequency supplied to the top-level `clock` input.

## Transmitter operation

The `tx_block` module uses four states:

1. **IDLE** — waits for `datawrite` to become high. The serial output is idle-high.
2. **START** — drives the start bit low for 16 timing ticks.
3. **DATATRANS** — transmits the nine data/parity bits, least-significant bit first.
4. **STOP** — drives the line high for one bit period before returning to IDLE.

When a transmission begins, the 9-bit input word is copied into an internal shift register. The register shifts right as each bit is sent.

## Receiver operation

The `rx_block` module also uses four states:

1. **IDLE** — waits for the serial input to go low.
2. **START** — waits eight timing ticks to reach approximately the middle of the start bit.
3. **DATABIT** — samples nine bits at 16-tick intervals and shifts them into `received_data`.
4. **STOP** — waits for the stop-bit interval before returning to IDLE.

The receiver exposes the reconstructed 9-bit word through `received_data` (connected to `rx_data[8:0]` at the top level).

**Current implementation note:** the receiver captures the parity bit as part of the 9-bit word, but does not yet calculate or flag a parity error. It also does not expose a separate `data_valid` or `frame_error` signal.

## Simulation

The included simulation screenshot shows the serial TX and RX signals and the received-data bus. In the displayed example, the input byte is `8'h9C`. Its even-parity bit is `0`, so the 9-bit data/parity word is `9'h09C`.

The waveform shows the received bus reaching `09C`, consistent with that example.

Add the waveform screenshot to the repository at:

```text
images/uart_simulation.png
```

## RTL schematic

The RTL schematic screenshot shows the top-level interconnection of the baud generator, parity generator, transmitter, and receiver.

Add the schematic screenshot to the repository at:

```text
images/uart_rtl_schematic.png
```

## Repository structure

A suggested repository layout is:

```text
uart-verilog/
├── README.md
├── rtl/
│   └── uart_prototype.v
├── simulation/
│   └── uart_simulation.v
└── images/
    ├── uart_simulation.png
    └── uart_rtl_schematic.png
```

Use the actual filenames from your project. If the testbench is not a separate source file, adjust the `simulation/` entry accordingly.

## Running the project in Vivado

1. Open **AMD Xilinx Vivado**.
2. Create a new RTL project.
3. Add the Verilog source file containing the modules.
4. Set `assembly_module` as the top module.
5. Add the testbench file as a simulation source, if available.
6. Set the simulation clock and reset appropriately.
7. Run **Behavioral Simulation**.
8. Inspect `tx_out`, `rx_line`, `rx_data`, and the relevant internal signals.
9. For FPGA implementation, select the target FPGA, add the appropriate XDC pin and clock constraints, and run synthesis and implementation.

The RTL assumes a 100 MHz clock for the baud-rate calculation. If a different clock frequency is used, the baud-generator counter value must be recalculated.

## Current scope and possible improvements

This repository documents the current RTL implementation. Possible future improvements include:

- Add parity checking and a parity-error output in the receiver.
- Add a `data_valid` pulse when a complete frame has been received.
- Add framing-error detection by checking the stop bit.
- Add a configurable baud-rate generator.
- Add loopback and randomized testbench cases.
- Verify the design on an FPGA board using physical UART connections.

## Tools

- Verilog HDL
- AMD Xilinx Vivado (simulation and RTL schematic)

## Author

**Diganta Biswas**

Electronics and Communication Engineering

---

*Note: The baud-rate calculation assumes a 100 MHz input clock. The supplied RTL and screenshots should be used as the reference for the current implementation; hardware operation should be verified with suitable clock and pin constraints on the target FPGA.*
