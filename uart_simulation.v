`timescale 1ns / 1ps

module uart_simulation;
    reg clk;
    reg reset;
    reg [7:0] data;
    reg datawrite;
    wire [8:0] rx_data;
    wire k;

    assembly_module f(
        .clock(clk),
        .reset(reset),
        .tx_data(data),
        .tx_out(k),
        .rx_line(k),
        .rx_data(rx_data),
        .datawrite(datawrite)
    );

    // 100 MHz clock (10 ns period)
    initial begin
        clk = 0;
        forever #5 clk = ~clk;
    end

    initial begin
        reset = 1;
        data = 8'h00;
        datawrite = 0;

        #100;
        @(negedge clk);
        reset = 0;

        #200;
        @(negedge clk);
        data = 8'b10011100;
        datawrite = 1;

       
        repeat (700) @(negedge clk);
        datawrite = 0;

       
        #1500000;
        $finish;
    end
endmodule
