
`timescale 1ns/1ps


module uart_tb;

reg clk;
reg rst_n;
reg tx_start;
reg [7:0] tx_data;

wire tx_serial;
wire tx_busy;
wire tx_done;

wire [7:0] rx_data;
wire rx_done;
wire framing_err;

integer errors;

//================================================
// UART LOOPBACK
//================================================

uart_top #(
.CLK_FREQ  (48_000_000),
.BAUD_RATE (1_000_000),
.DATA_BITS (8)
) dut (
.clk         (clk),
.rst_n       (rst_n),
.tx_start    (tx_start),
.tx_data     (tx_data),
.rx_serial   (tx_serial),
.tx_serial   (tx_serial),
.tx_busy     (tx_busy),
.tx_done     (tx_done),
.rx_data     (rx_data),
.rx_done     (rx_done),
.framing_err (framing_err)
);

//================================================
// 48 MHz CLOCK
//================================================

initial clk = 1'b0;
always #10.416667 clk = ~clk;

//================================================
// SEND BYTE TASK
//================================================

task send_byte;
input [7:0] b;
integer timeout;

begin
@(negedge clk);

while (tx_busy)
@(negedge clk);

tx_data  = b;
tx_start = 1'b1;

@(negedge clk);

tx_start = 1'b0;
tx_data  = 8'h00;

timeout = 0;

// Wait for RX completion
while (!rx_done && timeout < 5000) begin
@(negedge clk);
timeout = timeout + 1;
end

if (!rx_done) begin
$display(
"TIMEOUT: sent=0x%h received=0x%h",
b, rx_data
);

errors = errors + 1;
end
else begin
#1;

if ((rx_data !== b) || (framing_err !== 1'b0)) begin
$display(
"FAIL: sent=0x%h received=0x%h framing_err=%b",
b, rx_data, framing_err
);

errors = errors + 1;
end
else begin
$display(
"PASS: sent=0x%h received=0x%h",
b, rx_data
);
end
end
end
endtask

//================================================
// MAIN TEST
//================================================

initial begin

errors   = 0;
rst_n    = 1'b0;
tx_start = 1'b0;
tx_data  = 8'h00;

// Reset
#100;

@(negedge clk);
rst_n = 1'b1;

// Wait for reset synchronization
repeat (5)
@(negedge clk);

// Test cases
send_byte(8'hA5);
send_byte(8'h3C);
send_byte(8'h55);
send_byte(8'hFF);
send_byte(8'h00);

// Final result
#100;

$display("--------------------------------");
$display("UART SIMULATION COMPLETED");
$display("TOTAL ERRORS = %0d", errors);
$display("--------------------------------");

if (errors == 0)
$display("ALL TESTS PASSED");
else
$display("SOME TESTS FAILED");

$finish;

end

endmodule
