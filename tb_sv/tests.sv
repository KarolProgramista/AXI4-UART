import uart_pkg::*;

class tests;
    axi_helper axi;
    virtual clk_if clk;

    localparam int VERBOSE = 0;
    localparam int QUEUE_DEPTH = 16;
    localparam int RX_WAIT_TIMEOUT = 1000;

    int pass_count = 0;
    int fail_count = 0;
    int total_pass = 0;
    int total_fail = 0;

    localparam int d_count = 50;
    logic [7:0] data_queue [d_count];

    
    logic [7:0] ref_queue [$];

    function new(axi_helper axi, virtual clk_if clk);
        this.axi = axi;
        this.clk = clk;

        for (int i = 0; i < d_count; i++) begin
            data_queue[i] = 8'($urandom());
        end
    endfunction

    function automatic void error(string msg, logic [7:0] data);
        $error("[%0t][%s] DATA=0x%0h",
            $time, msg, data);
    endfunction

    function automatic void display(string msg, logic [7:0] data);
        if (VERBOSE == 0) return;
        $display("[%0t][%s] DATA=0x%0h",
            $time, msg, data);
    endfunction

    function automatic void mismatch(string msg, logic [7:0] expected, logic [7:0] got);
        $display("[%0t][%s] EXPECTED=0x%0h GOT=0x%0h",
            $time, msg, expected, got);
    endfunction

    function automatic void display_title(string title);
        if (VERBOSE == 1)
            $display("#####################");

        $display("# %s #", title);
        if (VERBOSE == 1)
            $display("#####################");
    endfunction

    function automatic void display_stats();
        if (VERBOSE == 1)
            $display("#####################");
        $display("PASS COUNT = %0d", pass_count);
        $display("FAIL COUNT = %0d", fail_count);
        if (VERBOSE == 1)
            $display("#####################");
        total_pass += pass_count;
        total_fail += fail_count;

        pass_count = 0;
        fail_count = 0;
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
        logic [31:0] rx_data;
        for (i = 0; i < d_count; i++) begin
            axi.read(32'(UART_REG_STATUS), status);
            if (status[UART_STAT_TX_FULL_BIT]) begin
                error("TX FULL", status[7:0]);
            end
            @(posedge clk.clk);
            axi.write(32'(UART_REG_TX_DATA), 32'(data_queue[i]));
            display("TX PUSH", data_queue[i]);
            if (controlled_push(data_queue[i]) == 0) begin
                error("Queue is full", data_queue[i]);
                disable test_in_out;
            end

            j = 0;
            axi.read(32'(UART_REG_STATUS), status);
            while (status[UART_STAT_RX_EMPTY_BIT]) begin
                @(posedge clk.clk);
                j++;
                if (j > RX_WAIT_TIMEOUT) begin
                    error("RX wait timeout", status[7:0]);
                    disable test_in_out;
                end
                axi.read(32'(UART_REG_STATUS), status);
            end

            axi.read(32'(UART_REG_RX_DATA), rx_data);
            if (ref_queue.size() > 0 && ref_queue[0] == rx_data[7:0]) begin
                pass_count++;
                display("RX POP MATCH", rx_data[7:0]);
                ref_queue.pop_front();
            end else if (ref_queue.size() > 0) begin
                fail_count++;
                mismatch("RX POP MISMATCH", ref_queue[0], rx_data[7:0]);
                ref_queue.pop_front();
            end else begin
                error("RX POP EMPTY", rx_data[7:0]);
            end
           
        end
    endtask

    task automatic test_status();
        logic [31:0] status;
        axi.read(32'(UART_REG_STATUS), status);
        if (status != (UART_STAT_TX_EMPTY_MASK & UART_STAT_RX_EMPTY_MASK)) begin
            if (!status[UART_STAT_TX_EMPTY_BIT])
                error("TX NOT EMPTY", status[7:0]);
            if (!status[UART_STAT_RX_EMPTY_BIT])
                error("RX NOT EMPTY", status[7:0]);
            if (status[UART_STAT_RX_EMPTY_BIT] && status[UART_STAT_TX_EMPTY_BIT])
                error("WRONG STATUS", status[7:0]);
            fail_count++;
            disable test_status;
        end

        // TODO: Add more tests
    endtask

    task automatic test_irq();
        $display("IRQ TEST");
    endtask

endclass