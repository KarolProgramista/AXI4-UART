import uart_pkg::*;

interface clk_if(input logic clk); endinterface
interface irq_if(input logic irq); endinterface

typedef class tests;

module tb_uart();
    logic clk = 0;
    logic reset_n = 1;

    always #5 clk <= ~clk;

    logic irq;
    logic tx;
    
    axi4_if uart_if  (.aresetn(reset_n), .aclk(clk));
    clk_if clk_if_inst(.clk(clk));
    irq_if irq_if_inst(.irq(irq));

    uart dut(.cpu_if(uart_if.slave), .irq(irq), .tx(tx), .rx(tx));

    axi_helper axi;
    tests tester;

    initial begin
        $dumpfile("wave.vcd");
        $dumpvars(0, tb_uart);
    end

    initial begin
        axi = new(uart_if.master);
        tester = new(axi, clk_if_inst, irq_if_inst);

        #10;
        reset_n <= 0;
        #5;
        reset_n <= 1;
        #10;

        @(posedge clk);
        tester.display_title("Test In Out");
        tester.test_in_out();
        tester.display_stats();

        #100;
        tester.display_title("Test Status");
        tester.test_status();
        tester.display_stats();

        #100;
        tester.display_title("Test IRQ");
        tester.test_irq();
        tester.display_stats();

        @(posedge clk);
        
        $display("##################################");
        $display("Total Pass: %0d", tester.total_pass);
        $display("Total Fail: %0d", tester.total_fail);

        $finish();
    end

endmodule
