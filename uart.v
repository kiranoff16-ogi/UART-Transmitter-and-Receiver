
`timescale 1ns/1ps

//====================================================
// UART TRANSMITTER
//====================================================
module uart_tx #(
    parameter DATA_BITS = 8
)(
    input wire clk,
    input wire rst_n,
    input wire os_tick,
    input wire tx_start,
    input wire [DATA_BITS-1:0] tx_data,
    output reg tx_serial,
    output reg tx_busy,
    output reg tx_done
);

    localparam IDX_WIDTH = (DATA_BITS <= 1) ? 1 : $clog2(DATA_BITS);

    localparam IDLE    = 3'd0,
               START   = 3'd1,
               DATA    = 3'd2,
               STOP    = 3'd3,
               CLEANUP = 3'd4;

    reg [2:0] state;
    reg [3:0] os_cnt;
    reg [IDX_WIDTH-1:0] bit_idx;
    reg [DATA_BITS-1:0] shift_reg;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            state     <= IDLE;
            os_cnt    <= 0;
            bit_idx   <= 0;
            shift_reg <= 0;
            tx_serial <= 1'b1;
            tx_busy   <= 1'b0;
            tx_done   <= 1'b0;
        end
        else begin
            tx_done <= 1'b0;

            case (state)

                IDLE: begin
                    tx_serial <= 1'b1;
                    tx_busy   <= 1'b0;
                    os_cnt    <= 0;
                    bit_idx   <= 0;

                    if (tx_start) begin
                        shift_reg <= tx_data;
                        tx_busy   <= 1'b1;
                        state     <= START;
                    end
                end

                START: begin
                    tx_serial <= 1'b0;

                    if (os_tick) begin
                        if (os_cnt == 15) begin
                            os_cnt <= 0;
                            state  <= DATA;
                        end
                        else
                            os_cnt <= os_cnt + 1'b1;
                    end
                end

                DATA: begin
                    tx_serial <= shift_reg[0];

                    if (os_tick) begin
                        if (os_cnt == 15) begin
                            os_cnt <= 0;

                            if (bit_idx == DATA_BITS-1) begin
                                bit_idx <= 0;
                                state   <= STOP;
                            end
                            else begin
                                shift_reg <= shift_reg >> 1;
                                bit_idx   <= bit_idx + 1'b1;
                            end
                        end
                        else
                            os_cnt <= os_cnt + 1'b1;
                    end
                end

                STOP: begin
                    tx_serial <= 1'b1;

                    if (os_tick) begin
                        if (os_cnt == 15) begin
                            os_cnt <= 0;
                            state  <= CLEANUP;
                        end
                        else
                            os_cnt <= os_cnt + 1'b1;
                    end
                end

                CLEANUP: begin
                    tx_busy <= 1'b0;
                    tx_done <= 1'b1;
                    state   <= IDLE;
                end

                default: state <= IDLE;

            endcase
        end
    end

endmodule


//====================================================
// UART RECEIVER
//====================================================
module uart_rx #(
    parameter DATA_BITS = 8
)(
    input wire clk,
    input wire rst_n,
    input wire os_tick,
    input wire rx_serial,
    output reg [DATA_BITS-1:0] rx_data,
    output reg rx_done,
    output reg framing_err
);

    localparam IDX_WIDTH = (DATA_BITS <= 1) ? 1 : $clog2(DATA_BITS);

    localparam RX_IDLE  = 2'd0,
               RX_START = 2'd1,
               RX_DATA  = 2'd2,
               RX_STOP  = 2'd3;

    reg [1:0] state;
    reg [3:0] os_cnt;
    reg [IDX_WIDTH-1:0] bit_idx;

    reg [DATA_BITS-1:0] data_buf;
    reg rx_sync1, rx_sync2;

    // Synchronize asynchronous RX input
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            rx_sync1 <= 1'b1;
            rx_sync2 <= 1'b1;
        end
        else begin
            rx_sync1 <= rx_serial;
            rx_sync2 <= rx_sync1;
        end
    end

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            state       <= RX_IDLE;
            os_cnt      <= 0;
            bit_idx     <= 0;
            data_buf    <= 0;
            rx_data     <= 0;
            rx_done     <= 0;
            framing_err <= 0;
        end
        else begin
            rx_done <= 1'b0;

            case (state)

                RX_IDLE: begin
                    os_cnt  <= 0;
                    bit_idx <= 0;

                    if (rx_sync2 == 1'b0) begin
                        state       <= RX_START;
                        framing_err <= 1'b0;
                    end
                end

                RX_START: begin
                    if (os_tick) begin
                        if (os_cnt == 7) begin
                            os_cnt <= 0;

                            if (rx_sync2 == 1'b0)
                                state <= RX_DATA;
                            else
                                state <= RX_IDLE;
                        end
                        else
                            os_cnt <= os_cnt + 1'b1;
                    end
                end

                RX_DATA: begin
                    if (os_tick) begin
                        if (os_cnt == 15) begin
                            os_cnt <= 0;
                            data_buf[bit_idx] <= rx_sync2;

                            if (bit_idx == DATA_BITS-1) begin
                                bit_idx <= 0;
                                state   <= RX_STOP;
                            end
                            else
                                bit_idx <= bit_idx + 1'b1;
                        end
                        else
                            os_cnt <= os_cnt + 1'b1;
                    end
                end

                RX_STOP: begin
                    if (os_tick) begin
                        if (os_cnt == 15) begin
                            os_cnt      <= 0;
                            rx_data     <= data_buf;
                            framing_err <= (rx_sync2 != 1'b1);
                            rx_done     <= 1'b1;
                            state       <= RX_IDLE;
                        end
                        else
                            os_cnt <= os_cnt + 1'b1;
                    end
                end

                default: state <= RX_IDLE;

            endcase
        end
    end

endmodule


//====================================================
// UART TOP
//====================================================
module uart_top #(
    parameter CLK_FREQ  = 50_000_000,
    parameter BAUD_RATE = 115200,
    parameter DATA_BITS = 8
)(
    input wire clk,
    input wire rst_n,
    input wire tx_start,
    input wire [DATA_BITS-1:0] tx_data,
    input wire rx_serial,
    output wire tx_serial,
    output wire tx_busy,
    output wire tx_done,
    output wire [DATA_BITS-1:0] rx_data,
    output wire rx_done,
    output wire framing_err
);

    localparam integer OS_DIV =
        CLK_FREQ / (BAUD_RATE * 16);

    localparam integer BAUD_CNT_WIDTH =
        (OS_DIV <= 1) ? 1 : $clog2(OS_DIV);

    // Parameter validation
    initial begin
        if (DATA_BITS < 1)
            $error("DATA_BITS must be >= 1");

        if (BAUD_RATE <= 0)
            $error("BAUD_RATE must be positive");

        if (CLK_FREQ <= 0 || CLK_FREQ < BAUD_RATE * 16)
            $error("Invalid clock frequency");

        if (BAUD_RATE > 0 &&
            CLK_FREQ > 0 &&
            (CLK_FREQ % (BAUD_RATE * 16)) != 0)
            $error("Clock frequency must be divisible by 16*BAUD_RATE");
    end

    // Asynchronous assertion, synchronous deassertion
    reg [1:0] rst_sync;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n)
            rst_sync <= 2'b00;
        else
            rst_sync <= {rst_sync[0], 1'b1};
    end

    wire rst_n_internal = rst_sync[1];

    // 16x baud tick generator
    reg [BAUD_CNT_WIDTH-1:0] baud_cnt;
    reg os_tick;

    always @(posedge clk or negedge rst_n_internal) begin
        if (!rst_n_internal) begin
            baud_cnt <= 0;
            os_tick  <= 0;
        end
        else begin
            if (baud_cnt == OS_DIV-1) begin
                baud_cnt <= 0;
                os_tick  <= 1'b1;
            end
            else begin
                baud_cnt <= baud_cnt + 1'b1;
                os_tick  <= 1'b0;
            end
        end
    end

    // TX instance
    uart_tx #(
        .DATA_BITS(DATA_BITS)
    ) u_tx (
        .clk(clk),
        .rst_n(rst_n_internal),
        .os_tick(os_tick),
        .tx_start(tx_start),
        .tx_data(tx_data),
        .tx_serial(tx_serial),
        .tx_busy(tx_busy),
        .tx_done(tx_done)
    );

    // RX instance
    uart_rx #(
        .DATA_BITS(DATA_BITS)
    ) u_rx (
        .clk(clk),
        .rst_n(rst_n_internal),
        .os_tick(os_tick),
        .rx_serial(rx_serial),
        .rx_data(rx_data),
        .rx_done(rx_done),
        .framing_err(framing_err)
    );

endmodule

