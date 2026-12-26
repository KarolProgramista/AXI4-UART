# AXI4-Lite UART module peripherial

A synthesizable, configurable **Universal Asynchronous Receiver-Transmitter (UART)** 8N1 protocol peripheral written in SystemVerilog with an **AXI4-Lite Slave** interface, integrated **TX/RX synchronous FIFOs**, and **16× oversampling** for clock-drift resilience.

## Features
- **Full-Duplex Asynchronous Serial (8N1)**
- **16× Oversampling Receiver (`uart_rx`)** with mid-bit sampling to tolerate clock drift (~±3–4% across a 10-bit frame) and filter line glitches
- **2-Stage Input Synchronizer (2-FF)** on the external `rx` pin to prevent metastability
- **Configurable TX & RX FIFOs** (`sync_fifo`) with **asynchronous read (FWFT)** for zero-latency AXI4-Lite reads and LUTRAM inference on small depths (16–64 bytes)
- **Runtime Baud Rate Generation** via memory-mapped `BAUD_DIV` register (supports dynamic speed changes without re-synthesis)
- **Sticky Error Reporting** (`FRAME_ERR`, `OVERRUN_ERR`) in the `STATUS` register (Write-1-to-Clear / sticky flags)
- **Configurable Interrupts** (`TX_EMPTY_IE`, `RX_NEMPTY_IE`, `RX_FULL_IE` `ERR_IE`)
- **Single Source of Truth Package** (`rtl/uart_pkg.sv`) defining register offsets, bit indices, and packed control structs
- **Synthesizable and FPGA-Friendly** design with LUTRAM inference for small FIFOs and no reliance on vendor-specific primitives

## Parameters
`rtl/uart.sv` parameters:

| Parameter | Description | Default |
|--|--|--|
| `TX_FIFO_DEPTH` | Depth of the transmit FIFO in bytes | 16 |
| `RX_FIFO_DEPTH` | Depth of the receive FIFO in bytes | 16 |

`rtl/axi4_if.sv` parameters:

| Parameter | Description | Default |
|--|--|--|
| `ADDR_WIDTH` | Width of the AXI4-Lite address bus | 32 |
| `DATA_WDITH` | Width of the AXI4-Lite data bus | 32 |
| `USER_WIDTH` | Width of the AXI4-Lite user signal | 1 |
| `ID_WIDTH` | Width of the AXI4-Lite ID signal | 1 |

## Registers
Interfacing with UART module is done via memeory-mapped registers defined in `rtl/uart_pkg.sv`. All registers are 32-bit aligned. Base address of the UART peripheral is defined by the system designer and should be used as the reference for all register offsets.
| Offset | Register | Access | Description |
|--|--|--|--|
| `0x00` | `TX_DATA` | Write | Transmit data register |
| `0x04` | `RX_DATA` | Read | Receive data register |
| `0x08` | `STATUS` | Read | Status register |
| `0x0C` | `CONTROL` | Read/Write | Control register |
| `0x10` | `BAUD_DIV` | Read/Write | Baud rate divisor register |

### `STATUS` Register

| Bit | Name | Description |
|--|--|--|
| 0 | `TX_FULL` | Transmit FIFO full flag |
| 1 | `TX_EMPTY` | Transmit FIFO empty flag |
| 2 | `RX_EMPTY` | Receive FIFO empty flag |
| 3 | `RX_FULL` | Receive FIFO full flag |
| 4 | `FRAME_ERR` | Frame error flag |
| 5 | `OVERRUN_ERR` | Overrun error flag |

### `CONTROL` Register

| Bit | Name | Description |
|--|--|--|
| 0 | `TX_EMPTY_IE` | Transmit FIFO empty interrupt enable |
| 1 | `RX_NEMPTY_IE` | Receive FIFO not empty interrupt enable |
| 2 | `RX_FULL_IE` | Receive FIFO full interrupt enable |
| 3 | `ERR_IE` | Error interrupt enable |
| 4 | `RX_RST` | Receive FIFO reset |
| 5 | `TX_RST` | Transmit FIFO reset |
| 6 | `TX_DISABLE` | Transmit disable |
| 7 | `RX_DISABLE` | Receive disable |

## Baud Rate Calculation

The baud rate of the UART is determined by the `BAUD_DIV` register. The actual baud rate can be calculated using the following formula:

$$$
\text{Baud Rate} = \frac{\text{System Clock Frequency}}{BAUD\_DIV}
$$$

Where `System Clock Frequency` is the frequency of the clock driving the UART module and `BAUD_DIV` is the value programmed in the `BAUD_DIV` register. **CONSTRAINT:** `BAUD_DIV` >= 16 for oversampling.

## Queueing policy
When FIFO (RX or TX) is full it does not accept any more data until space becomes available and the input is lost. User should check, if TX FIFO has space before writing. User should empty RX FIFO as soon as possible after data is received to avoid data loss. If data is lost due to RX FIFO overflow the `OVERRUN_ERR` flag in the `STATUS` register will be set.

If `TX_DISABLE` is set in the `CONTROL` register, the UART will not transmit any data even if there is data in the TX FIFO, however it will accept wirtes to TX FIFO. If `RX_DISABLE` is set, the UART will receive incoming data to avoid frame errors after renabling, but this data will not be pushed into RX FIFO and `OVERRUN_ERR` will be set for this data loss.

## Synthesis and Timing

## Running
By default the Makefile uses `verilator` for simulation. It also has Vivado support. Testbench generates a VCD file for waveform viewing saved in `wave.vcd`.
```bash
make # Building and running the testbench
make xsim-sim # Running simulation with Vivado XSIM
```
**WARNING:** You need `verilator` version 5.042 or higher. If you encounter convergence errors, update `verilator` to the latest (>= 5.054) version.

## Verification checklist
- [x] Back-to-back transmission test
- [x] Full status tests
- [x] Error handling tests
- [x] IRQ handling tests
- [x] Module control tests
- [ ] SVA checks
- [ ] Synthesis and timing verification
