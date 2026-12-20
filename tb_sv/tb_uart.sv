import uart_pkg::*;

module tb_uart();

    logic clk = 0;
    logic reset_n = 1;

    always #5 clk <= ~clk;

    logic irq;
    logic tx;
    
    axi4_if uart_if  (.aresetn(reset_n), .aclk(clk));
    uart dut(.cpu_if(uart_if.slave), .irq(irq), .tx(tx), .rx(tx));

    axi_helper axi;

    localparam int d_count = 50;
    logic [7:0] data_queue [d_count];

    localparam int QUEUE_DEPTH = 16;
    logic [7:0] ref_queue [$];

    localparam int TX_WAIT_TIMEOUT = 1000;

    function automatic void error(string msg, logic [7:0] data);
        $error("[%0t][%s] DATA=0x%0h",
            $time, msg, data);
    endfunction

    function automatic int controlled_push(logic [7:0] data);
        if (ref_queue.size() < QUEUE_DEPTH) begin
            ref_queue.push_back(data);
            return 1;
        end else begin
            return 0;
        end
    endfunction

    task automatic test_in_out();
        int i;
        int j = 0;
        logic [31:0] status;
        for (i = 0; i < d_count; i++) begin
            axi.read(32'(UART_REG_STATUS), status);
            while (status[UART_STAT_TX_FULL_BIT]) begin
                @(posedge clk);
                axi.read(32'(UART_REG_STATUS), status);
                j++;
                if (j > TX_WAIT_TIMEOUT) begin
                    error("TX wait timeout", data_queue[i]);
                    disable test_in_out;
                end
            end

            if (controlled_push(data_queue[i]) == 0) begin
                error("Queue is full", data_queue[i]);
                disable test_in_out;
            end
        end
    endtask

    initial begin
        $dumpfile("wave.vcd");
        $dumpvars(0, tb_uart);
    end

    initial begin
        axi = new(uart_if.master);
        for (int i = 0; i < d_count; i++) begin
            data_queue[i] = 8'($urandom());
        end

        #10;
        reset_n <= 0;
        #5;
        reset_n <= 1;
        #10;

        @(posedge clk);

        test_in_out();
        #5000;

        $finish();
    end

endmodule
