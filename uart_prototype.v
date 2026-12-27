`timescale 1ns / 1ps

module parity(
    input [7:0] data,
    output [8:0] tx_data,
    input clk
);
    wire k;
    assign k = ^data;
    assign tx_data = {k, data[7:0]};
endmodule

module rx_block(
    output reg [8:0] received_data,
    input clk,
    input reset,
    input s_tick,
    input rx_line
);
    reg [3:0] tick_count;
    reg [3:0] bit_count;
    localparam IDLE    = 2'b00;
    localparam START   = 2'b01;
    localparam DATABIT = 2'b10;
    localparam STOP    = 2'b11;
    reg [1:0] state;

    always @(posedge clk or posedge reset) begin
        if (reset) begin
            tick_count    <= 0;
            bit_count     <= 0;
            received_data <= 0;
            state         <= IDLE;
        end else begin
            if (s_tick) begin
                case (state)
                    IDLE: begin
                        if (rx_line == 1'b0) begin
                            tick_count <= 0;
                            bit_count  <= 0;
                            state      <= START;
                        end
                    end
                    START: begin
                        if (tick_count == 7) begin
                            tick_count <= 0;
                            state      <= DATABIT;
                        end else begin
                            tick_count <= tick_count + 1;
                        end
                    end
                    DATABIT: begin
                        if (tick_count == 15) begin
                            tick_count    <= 0;
                            received_data <= {rx_line, received_data[8:1]};
                            if (bit_count == 8) begin
                                state <= STOP;
                            end else begin
                                bit_count <= bit_count + 1;
                            end
                        end else begin
                            tick_count <= tick_count + 1;
                        end
                    end
                    STOP: begin
                        if (tick_count == 15) begin // Wait out the full stop bit duration
                            tick_count <= 0;
                            state      <= IDLE;
                        end else begin
                            tick_count <= tick_count + 1'b1;
                        end
                    end
                    default: state <= IDLE;
                endcase
            end
        end
    end
endmodule

module tx_block(
    input reset,
    input clk,
    input s_tick,
    input [8:0] transmit_data_in,
    output tx_line_out,
    input datawrite
);
    reg tx_line;
    assign tx_line_out = tx_line;
    reg [8:0] transmit_data;
    reg [3:0] bit_count;
    reg [3:0] tick_count;
    localparam IDLE      = 2'b00;
    localparam START     = 2'b01;
    localparam DATATRANS = 2'b10;
    localparam STOP      = 2'b11;
    reg [1:0] state;

    always @(posedge clk or posedge reset) begin
        if (reset) begin
            tx_line    <= 1'b1;
            bit_count  <= 0;
            tick_count <= 0;
            state      <= IDLE;
        end else begin
            if (s_tick) begin
                case (state)
                    IDLE: begin
                        if (datawrite) begin
                            state         <= START;
                            tx_line       <= 1'b0;
                            tick_count    <= 0;
                            bit_count     <= 0;
                            transmit_data <= transmit_data_in;
                        end
                    end
                    START: begin
                        if (tick_count == 15) begin
                            state         <= DATATRANS;
                            tick_count    <= 0;
                            // FIXED: Drive Bit 0 immediately and shift for Bit 1
                            tx_line       <= transmit_data[0];
                            transmit_data <= {1'b0, transmit_data[8:1]};
                        end else begin
                            tick_count <= tick_count + 1;
                        end
                    end
                    DATATRANS: begin
                        if (tick_count == 15) begin
                            tick_count <= 0;
                            if (bit_count == 8) begin
                                state   <= STOP;
                                tx_line <= 1'b1;
                            end else begin
                                bit_count     <= bit_count + 1;
                                tx_line       <= transmit_data[0];
                                transmit_data <= {1'b0, transmit_data[8:1]};
                            end
                        end else begin
                            tick_count <= tick_count + 1;
                        end
                    end
                    STOP: begin
                        if (tick_count == 15) begin // Wait out the full stop bit duration
                            tick_count <= 0;
                            state      <= IDLE;
                        end else begin
                            tick_count <= tick_count + 1'b1;
                        end
                    end
                    default: state <= IDLE;
                endcase
            end
        end
    end
endmodule

module baud_gen(
    input clk,
    input reset,
    output s_tick
);
    reg [12:0] counter;
    reg stick;

    always @(posedge clk or posedge reset) begin
        if (reset) begin
            counter <= 0;
            stick   <= 1'b0;
        end else begin
            // FIXED: 650 for 9600 baud on a 100 MHz clock (651 ticks: 0 to 650)
            if (counter == 650) begin
                counter <= 0;
                stick   <= 1'b1;
            end else begin
                counter <= counter + 1'b1;
                stick   <= 1'b0;
            end
        end
    end

    assign s_tick = stick;
endmodule

module assembly_module(
    input clock,
    input [7:0] tx_data,
    input reset,
    input rx_line,
    output [8:0] rx_data,
    input datawrite,
    output tx_out
);
    wire [8:0] parity_data;
    wire tick;

    parity x(.data(tx_data), .tx_data(parity_data), .clk(clock));
    baud_gen k(.clk(clock), .s_tick(tick), .reset(reset));
    rx_block y(.clk(clock), .reset(reset), .s_tick(tick), .rx_line(rx_line), .received_data(rx_data));
    tx_block z(.clk(clock), .reset(reset), .s_tick(tick), .tx_line_out(tx_out), .datawrite(datawrite), .transmit_data_in(parity_data));
endmodule
