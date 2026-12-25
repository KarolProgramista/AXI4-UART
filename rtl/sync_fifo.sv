module sync_fifo
    #(parameter int DATA_WIDTH = 8, parameter int DEPTH = 16)
    (clk, reset_n, data_in, we, advance, data_out, full, empty);
    
    localparam int PtrWidth = $clog2(DEPTH);
    localparam int CountWidth = $clog2(DEPTH + 1);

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
    logic [CountWidth-1:0] count;

    assign empty = (count == CountWidth'(0));
    assign full = (count == CountWidth'(DEPTH));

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

    always @(posedge clk or negedge reset_n) begin
        if (!reset_n) begin
            count <= CountWidth'(0);
        end else begin
            if (we && !full && !(advance && !empty)) begin
                count <= count + 1;
            end else if (advance && !empty && !(we && !full)) begin
                count <= count - 1;
            end
        end
    end

endmodule
