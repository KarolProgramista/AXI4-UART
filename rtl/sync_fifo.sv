module sync_fifo 
    #(parameter int DATA_WIDTH = 8, parameter int DEPTH = 16)
    (clk, reset, data_in, we, advance, data_out, full);
    
    input logic clk;
    input logic reset;

    input [DATA_WIDTH-1:0] data_in;
    input we;
    input advance;

    output [DATA_WIDTH-1:0] data_out;
    output full;
endmodule
