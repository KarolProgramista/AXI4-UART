module tb_uart();

    logic clk = 0;
    logic reset_n = 1;

    always #5 clk <= ~clk;

    logic irq;
    logic tx;
    
    axi4_if uart_if  (.aresetn(reset_n), .aclk(clk));
    uart dut(.cpu_if(uart_if.slave), .irq(irq), .tx(tx), .rx(tx));

    generator gen;
    driver drv;
    monitor mon;
    scoreboard scb;

    mailbox #(transaction) gen2drv_mbx;
    mailbox #(transaction) mon2scb_mbx;

    initial begin
        $dumpfile("wave.vcd");
        $dumpvars(0, tb_uart);
    end

    initial begin
        gen2drv_mbx = new();
        mon2scb_mbx = new();

        gen = new(gen2drv_mbx);
        drv = new(uart_if.master, gen2drv_mbx);
        mon = new(uart_if.monitor, mon2scb_mbx);
        scb = new(mon2scb_mbx);

        #10;
        reset_n <= 0;
        #5;
        reset_n <= 1;
        #10;

        fork
            gen.run_random();
            drv.run();
            mon.run();
            scb.run();
        join_none

        @(posedge clk);

        #5000;

        $finish();
    end

endmodule
