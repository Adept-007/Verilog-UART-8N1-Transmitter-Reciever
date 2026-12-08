# Verilog UART (8N1) Transceiver

A synthesizable, parameterized **8N1 UART** (1 start bit, 8 data bits LSB-first, no parity, 1 stop bit) transmitter and receiver implemented in Verilog, verified via a self-checking loopback testbench and implemented in Xilinx Vivado with full timing closure.

Default configuration targets a **27 MHz** system clock and **115,200 baud** (`234` clock cycles per bit).

## Features

* **Configurable Parameters:** Parameterized `CLK_FREQ` (MHz) and `BAUD_RATE` (bps) across TX and RX.
* **Transmitter (`uart_tx`):**
  * Standard `valid`/`ready` handshake (`tx_data_valid` & `tx_data_ready`).
  * Internal byte latch (`tx_data_latch`) isolating ongoing serialization from upstream data changes.
  * Glitch-free registered `tx_pin` output (idles high).
* **Receiver (`uart_rx`):**
  * 2-flip-flop synchronizer on `uartRx` for metastability protection on asynchronous serial inputs.
  * Mid-bit sampling with false start-bit glitch rejection and stop-bit validation.
  * Single-clock-cycle `byteReady` valid strobe.
* **Verification (`testbench`):**
  * Scoreboard-driven self-checking loopback testbench covering reset handshakes, single-byte boundary patterns, and back-to-back bursts.



## Top-Level Ports (`uart_top`)

| Port | Direction | Width | Description |
| :--- | :--- | :--- | :--- |
| `clk` | Input | 1 | System clock (default 27 MHz) |
| `rst_n` | Input | 1 | Active-low asynchronous reset |
| `tx_data` | Input | 8 | Parallel byte to transmit |
| `tx_data_valid` | Input | 1 | High when `tx_data` holds a valid byte |
| `tx_data_ready` | Output | 1 | High when transmitter is ready to accept a byte |
| `rxByte` | Output | 8 | Latched byte received by `uart_rx` |
| `byteReady` | Output | 1 | 1-clock-cycle pulse indicating `rxByte` is valid |

## Post-Synthesis Schematic

<img width="500" height="277" alt="Screenshot 2026-12-08 203401" src="https://github.com/user-attachments/assets/98a16e65-a75c-40e7-b5ed-a50113ba36a5" />


## FPGA Implementation Results

Synthesized and implemented in **Xilinx Vivado** targeting **Kintex-7 (`xc7k70t`)** with a **27 MHz (`37.037 ns`)** clock constraint.

### Resource Utilization

| Resource | Used | Available | Utilization |
| :--- | :--- | :--- | :--- |
| **LUT** | 48 | 41,000 | 0.12% |
| **Flip-Flops (FF)** | 58 | 82,000 | 0.07% |
| **I/O** | 21 | 300 | 7.00% |

<img width="274" height="143" alt="Screenshot 2026-12-08 204002" src="https://github.com/user-attachments/assets/3f7681bf-b7c4-4f4b-a159-9e160ce0a2af" />


### Post-Implementation Timing (`sys_clk` @ 27 MHz)

| Metric | Value | Violations |
| :--- | :--- | :--- |
| **Worst Negative Slack (Setup / WNS)** | `+33.984 ns` (`0.000 ns` TNS) | 0 / 87 endpoints |
| **Worst Hold Slack (Hold / WHS)** | `+0.125 ns` (`0.000 ns` THS) | 0 / 87 endpoints |
| **Worst Pulse Width Slack (WPWS)** | `+18.118 ns` (`0.000 ns` TPWS) | 0 / 59 endpoints |
| **Critical Path Delay ($T_{\min}$)** | `3.053 ns` | — |
| **Estimated $F_{\max}$** | **`327.55 MHz`** | >12x margin over 27 MHz |

<img width="321" height="125" alt="Screenshot 2026-12-08 204117" src="https://github.com/user-attachments/assets/5bc4f533-34ff-46d2-b8a5-bb3992469007" />


## Simulation & Verification

The self-checking testbench verifies 9 bytes across three test groups:
1. **Reset & Immediate Handshake:** Confirms `tx_data_ready` stays `0` during reset and properly accepts `0x55` asserted immediately on reset release.
2. **Single-Byte Transfers:** Verifies `0x53`, `0x00`, `0xFF`, and `0xA5` with idle gaps.
3. **Back-to-Back Burst:** Streams `0x12`, `0x34`, `0x56`, and `0x78` consecutively on the earliest valid handshake edges.

### Running in Vivado XSim

1. Add `uart_tx.v`, `uart_rx.v`, and `uart_top.v` as **Design Sources**, and `uart_timing.xdc` as a **Constraint Source**.
2. Add `testbench.v` as a **Simulation Source** and set it as simulation top.
3. Click **Run Behavioral Simulation**, then run `run -all` (or at least `1 ms`), as 9 bytes at 115,200 baud require ~0.85 ms of simulation time.

### Running with Icarus Verilog

```bash
iverilog -o uart_sim rtl/uart_tx.v rtl/uart_rx.v rtl/uart_top.v tb/testbench.v
vvp uart_sim
```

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
