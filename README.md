# Verilog UART (8N1) Transmitter & Receiver

A synthesizable **8N1 UART** (1 start bit, 8 data bits LSB-first, no parity, 1 stop bit) transmitter and receiver written in Verilog-2001, paired with a loopback top-level wrapper and a self-checking testbench.

Default timing is configured for a **27 MHz** system clock and **115,200 baud** (`234` clock cycles per bit, `+0.16%` baud error).

## Features

* **Configurable Timing:** Parameterized `CLK_FREQ` (in MHz) and `BAUD_RATE` across TX and RX.
* **Transmitter (`uart_tx`):**
  * Standard `valid`/`ready` handshake (`tx_data_valid` & `tx_data_ready`).
  * Internal byte latch so upstream data can change immediately after the handshake.
  * Glitch-free registered `tx_pin` output (idles high).
* **Receiver (`uart_rx`):**
  * 2-flip-flop input synchronizer on `uartRx` to prevent metastability on asynchronous serial lines.
  * Mid-bit sampling with false start-bit glitch rejection.
  * Stop-bit validation and single-clock-cycle `byteReady` strobe.
* **Verification (`testbench`):**
  * Scoreboard-driven loopback testbench covering reset behavior, single-byte transfers, and back-to-back bursts.

## Repository Structure

```text
.
├── uart_tx.v     # 4-state FSM UART transmitter
├── uart_rx.v     # 5-state FSM UART receiver with 2-FF synchronizer
├── uart_top.v    # Internal loopback wrapper (tx_pin -> uartRx)
└── testbench.v   # Self-checking loopback testbench
```

## Module Overview

### Parameters (`uart_tx`, `uart_rx`)

| Parameter | Default | Description |
| :--- | :--- | :--- |
| `CLK_FREQ` | `27` | System clock frequency in MHz |
| `BAUD_RATE` | `115200` | Target serial baud rate in bps |

### Top-Level Ports (`uart_top`)

| Port | Direction | Width | Description |
| :--- | :--- | :--- | :--- |
| `clk` | Input | 1 | System clock |
| `rst_n` | Input | 1 | Active-low asynchronous reset |
| `tx_data` | Input | 8 | Parallel byte to transmit |
| `tx_data_valid` | Input | 1 | High when `tx_data` holds a valid byte |
| `tx_data_ready` | Output | 1 | High when transmitter can accept a new byte |
| `rxByte` | Output | 8 | Latched byte received by `uart_rx` |
| `byteReady` | Output | 1 | 1-clock-cycle pulse indicating `rxByte` is valid |

### FSM States

* **`uart_tx` (4 states):** `IDLE` -> `START` -> `SEND_BYTE` (8 bits, LSB first) -> `STOP` -> `IDLE`
* **`uart_rx` (5 states):** `IDLE` -> `START_BIT` (wait half bit & verify low) -> `READ_WAIT` / `READ` (sample center of each bit) -> `STOP_BIT` (verify high & pulse `byteReady`) -> `IDLE`

## Simulation & Verification

The self-checking testbench verifies 9 bytes across three scenarios:
1. **Reset & Immediate Handshake:** Confirms `tx_data_ready` stays low during reset and cleanly accepts `0x55` asserted immediately upon reset release.
2. **Single-Byte Transfers:** Sends `0x53`, `0x00`, `0xFF`, and `0xA5` with idle gaps.
3. **Back-to-Back Burst:** Streams `0x12`, `0x34`, `0x56`, and `0x78` consecutively on the earliest valid handshake edges.

### Running with Icarus Verilog

```bash
iverilog -o uart_sim uart_tx.v uart_rx.v uart_top.v testbench.v
vvp uart_sim
```

To inspect waveforms in GTKWave:

```bash
gtkwave uart_top_tb.vcd
```

### Running in Vivado XSim

1. Add `uart_tx.v`, `uart_rx.v`, and `uart_top.v` as **Design Sources**.
2. Add `testbench.v` as a **Simulation Source** and set `testbench` as the simulation top.
3. Click **Run Behavioral Simulation**, then run for at least **`1 ms`** (or `run -all` in the Tcl console), as 9 bytes at 115,200 baud require ~0.85 ms of simulation time.

### Expected Console Output

```text
[PASS] ... ns: tx_data_ready is 0 during reset , got 0
[PASS] ... ns:  Byte #0 matched->0x55
[PASS] ... ns:  Byte #1 matched->0x53
[PASS] ... ns:  Byte #2 matched->0x00
[PASS] ... ns:  Byte #3 matched->0xff
[PASS] ... ns:  Byte #4 matched->0xa5
[PASS] ... ns:  Byte #5 matched->0x12
[PASS] ... ns:  Byte #6 matched->0x34
[PASS] ... ns:  Byte #7 matched->0x56
[PASS] ... ns:  Byte #8 matched->0x78
=======================================
ALL TESTS PASSED (9/9 bytes verified)
=======================================
```
