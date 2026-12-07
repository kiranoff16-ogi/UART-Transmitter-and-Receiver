# UART Transmitter and Receiver using Verilog

## Overview
This project implements a parameterized UART (Universal Asynchronous Receiver-Transmitter) with independent transmitter and receiver modules using Verilog HDL. The design supports serial data transmission and reception with configurable clock frequency, baud rate, and data width.

A loopback configuration is used to verify the transmitted data through the receiver.

## Design Specifications

| Parameter | Value |
|---|---|
| Data Width | 8 bits |
| Clock Frequency | 48 MHz |
| Baud Rate | 1 Mbps |
| Oversampling Rate | 16x |
| Communication | Serial, Full-Duplex TX/RX Architecture |
| HDL | Verilog |
| Simulation Tool | ModelSim |

## Features

- Parameterized UART transmitter and receiver.
- FSM-based TX and RX control logic.
- Configurable clock frequency and baud rate.
- 16x baud-rate tick generation.
- Start bit, 8 data bits and stop bit handling.
- LSB-first serial data transmission.
- Two-flip-flop synchronizer for asynchronous RX input.
- Active-low reset with asynchronous assertion and synchronous deassertion.
- Framing error detection.
- TX busy and TX done status signals.
- RX done status signal.

## Architecture

The design consists of three main modules:

1. **UART Transmitter (uart_tx):** Implements serial data transmission using an FSM, shift register and bit counter.
2. **UART Receiver (uart_rx):** Detects the start bit, samples incoming serial data and reconstructs the received byte using an FSM.
3. **UART Top Module (uart_top):** Integrates the transmitter, receiver, reset synchronization and 16x baud-rate tick generator.

## Testbench and Simulation

The design is verified using a Verilog testbench in ModelSim with a loopback connection between the transmitter and receiver.

The testbench includes:
- Reset operation.
- Serial data transmission and reception.
- Automatic comparison of transmitted and received data.
- Timeout checking for receiver completion.
- Framing error checking.
- Error counting and PASS/FAIL reporting.

### Test Cases

| Transmitted Data | Received Data | Result |
|---|---|---|
| 0xA5 | 0xA5 | PASS |
| 0x3C | 0x3C | PASS |
| 0x55 | 0x55 | PASS |
| 0xFF | 0xFF | PASS |
| 0x00 | 0x00 | PASS |

**Simulation Result:** All five test cases passed with zero errors.

## How to Simulate in ModelSim

1. Open ModelSim.
2. Create a new project or working directory.
3. Add `uart.v` and `uart_tb.v`.
4. Compile both Verilog files.
5. Start simulation with `uart_tb` as the top module.
6. Run the simulation and observe the waveforms.

### ModelSim Commands

```tcl
vlib work
vlog rtl/uart.v
vlog testbench/uart_tb.v
vsim work.uart_tb
add wave -r /*
run -all
```

## Project Structure

```text
UART-Transmitter-Receiver/
│
├── rtl/
│   └── uart.v
│
├── testbench/
│   └── uart_tb.v
│
├── README.md
└── .gitignore
```

## Tools Used

- Verilog HDL
- ModelSim

## Author

**Sai Kiran**

M.Tech – VLSI  
Indian Institute of Technology Tirupati

---

*Developed as part of learning RTL Design and Verilog HDL.*
