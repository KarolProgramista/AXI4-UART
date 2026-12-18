module tb_uart();

    logic clk = 0;
    logic reset_n = 1;

    always #5 clk <= ~clk;

    logic irq;
    logic tx;
    logic rx;
    
    axi4_if #(.ADDR_WIDTH(5)) uart_if  (.aresetn(reset_n), .aclk(clk));
    uart dut(.cpu_if(uart_if.slave), .irq(irq), .tx(tx), .rx(rx));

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

        $finish();
    end

endmodule
