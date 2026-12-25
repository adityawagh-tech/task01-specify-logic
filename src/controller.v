// Task 01 "Specify logic": controller for the truth table in practice-data.csv
`timescale 1ns/1ps

module controller (
    input  wire clk,       // output changes only on the rising edge
    input  wire reset,     // active-high, synchronous
    input  wire enable,    // 0 forces the output to 0
    input  wire input_a,
    input  wire input_b,
    output reg  y
);

    always @(posedge clk) begin
        if (reset)
            y <= 1'b0;
        else
            y <= enable & input_a & input_b;
    end

endmodule
