module sync_fifo
    #(parameter int DATA_WIDTH = 8, parameter int DEPTH = 16)
    (clk, reset_n, data_in, we, advance, data_out, full, empty);
    
    localparam int PtrWidth = $clog2(DEPTH);

    input logic clk;
    input logic reset_n;

    input logic [DATA_WIDTH-1:0] data_in;
    input logic we;
    input logic advance;

    output logic [DATA_WIDTH-1:0] data_out;
    output logic full;
    output logic empty;
    
    logic [DATA_WIDTH-1:0] queue [DEPTH];
    logic [PtrWidth-1:0] r_ptr;
    logic [PtrWidth-1:0] w_ptr;

    assign empty = (r_ptr == w_ptr);
    assign full = /*r_ptr > w_ptr ? (r_ptr-w_ptr == PtrWidth'(DEPTH)-1) : */ (w_ptr-r_ptr == PtrWidth'(DEPTH-1));

    assign data_out = queue[r_ptr];

    always @(posedge clk or negedge reset_n) begin
        if (!reset_n) begin
            r_ptr <= PtrWidth'(0);
            w_ptr <= PtrWidth'(0);
        end else begin
            if (advance && !empty) begin
                r_ptr <= r_ptr + 1;
            end

            if (we && !full) begin
                w_ptr <= w_ptr + 1;
                queue[w_ptr] <= data_in;
            end
        end
    end

endmodule
