module tb_uart();

    logic clk = 0;
    always #5 clk <= ~clk;

    logic reset_n = 1;

    logic irq;
    axi4_if #(.ADDR_WIDTH(5)) uart_if  (.aresetn(reset_n), .aclk(clk));
    uart dut(.cpu_if(uart_if.slave), .irq(irq));

    initial begin
        $dumpfile("wave.vcd");
        $dumpvars(0, tb_uart);
    end

    initial begin
        $display("Hello");
        #10;
        $finish();
    end

endmodule
