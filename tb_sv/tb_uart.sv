module tb_uart();

    logic clk = 0;
    always #5 clk <= ~clk;

    logic reset_n = 1;

    logic irq;
    axi4_if #(.ADDR_WIDTH(5)) uart_if  (.aresetn(reset_n), .aclk(clk));
    uart dut(.cpu_if(uart_if.slave), .irq(irq));

    logic we = 0;
    logic advance = 0;
    logic  [7:0] data_in;
    logic [7:0] data_out;
    logic full;
    logic empty;

    sync_fifo fifo (.clk(uart_if.aclk), .reset_n(uart_if.aresetn),
        .we(we), .advance(advance), .data_in(data_in),
        .full(full), .empty(empty), .data_out(data_out));

    initial begin
        $dumpfile("wave.vcd");
        $dumpvars(0, tb_uart);
    end

    initial begin
        #10;
        reset_n <= 0;
        #5;
        reset_n <= 1;
        #10;
        @(negedge clk);
        we = 1'b1;
        for (int i=0; i < 16; i++) begin
            @(posedge clk);
        end
        $display(full, empty);
        
        @(negedge clk);
        advance = 1'b1;
        we = 1'b0;
        @(posedge clk);
        #1;
        $display(full, empty);
        @(negedge clk);
        we = 1'b1;
        advance = 1'b0;
        @(posedge clk);
        #1;
        $display(full, empty);
        @(negedge clk);
        advance = 1'b1;
        we = 1'b0;
        @(posedge clk);
        #1;
        $display(full, empty);
        @(negedge clk);
        we = 1'b1;
        advance = 1'b0;
        @(posedge clk);
        #1;
        $display(full, empty);
        @(negedge clk);
        we = 1'b0;
        advance = 1'b1;

        for (int i=0; i < 16; i++) begin
            @(posedge clk);
        end
        $display(full, empty);
        
        @(negedge clk);
        we = 1'b1;
        advance = 1'b0;
        @(posedge clk);
        #1;
        $display(full, empty);
        @(negedge clk);
        we = 1'b0;
        advance = 1'b1;
        @(posedge clk);
        #1;
        $display(full, empty);

        $finish();
    end

endmodule
