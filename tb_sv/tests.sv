import uart_pkg::*;

class tests;
    axi_helper axi;
    virtual clk_if clk;

    localparam int VERBOSE = 1;
    localparam int QUEUE_DEPTH = 16;
    localparam int RX_WAIT_TIMEOUT = 1000;
    localparam int TX_WAIT_TIMEOUT = 1000;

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
        $display("[%0t][%s] DATA=0x%0h",
            $time, msg, data);
        fail_count++;
    endfunction

    function automatic void display(string msg, logic [7:0] data);
        if (VERBOSE == 0) return;
        $display("[%0t][%s] DATA=0x%0h",
            $time, msg, data);
    endfunction

    function automatic void mismatch(string msg, logic [7:0] expected, logic [7:0] got);
        $display("[%0t][%s] EXPECTED=0x%0h GOT=0x%0h",
            $time, msg, expected, got);
        fail_count++;
    endfunction

    function automatic void display_title(string title);
        if (VERBOSE == 1)
            $display("#####################");

        $display("# [%0t] %s #", $time, title);
        if (VERBOSE == 1)
            $display("#####################");
    endfunction

    function automatic void display_subtitle(string title);
        $display("# [%0t] %s #", $time, title);
    endfunction

    function automatic void display_stats();
        $display("PASS COUNT = %0d", pass_count);
        $display("FAIL COUNT = %0d", fail_count);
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
                disable test_in_out;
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
                mismatch("RX POP MISMATCH", ref_queue[0], rx_data[7:0]);
                ref_queue.pop_front();
            end else begin
                error("RX POP EMPTY", rx_data[7:0]);
            end
           
        end
    endtask

    task automatic test_status();
        logic [31:0] status;
        logic [31:0] control = 0;
        logic [31:0] tx_data = 32'hBE;
        int timer = 0;
        int i = 0;

        axi.read(32'(UART_REG_STATUS), status);
        if (status != (UART_STAT_TX_EMPTY_MASK | UART_STAT_RX_EMPTY_MASK)) begin
            if (!status[UART_STAT_TX_EMPTY_BIT])
                error("TX NOT EMPTY", status[7:0]);
            if (!status[UART_STAT_RX_EMPTY_BIT])
                error("RX NOT EMPTY", status[7:0]);
            if (status[UART_STAT_RX_EMPTY_BIT] && status[UART_STAT_TX_EMPTY_BIT])
                error("WRONG STATUS", status[7:0]);
            disable test_status;
        end else begin
            pass_count++;
            display("AFTER IN/OUT STATUS OK", status[7:0]);
        end

        @(posedge clk.clk);
        helper_test_queue_reset();

        @(posedge clk.clk);
        helper_test_full_queue_rx_tx();
        

    endtask

    task automatic helper_test_full_queue_rx_tx();
        display_subtitle("HELPER TEST FULL QUEUE RX/TX");
        helper_test_tx_full_queue();
        @(posedge clk.clk);
        helper_test_rx_full_queue();
    endtask

    task automatic helper_test_queue_reset();
        logic [31:0] status;
        logic [31:0] control = 0;
        int timer = 0;
        
        display_subtitle("HELPER TEST QUEUE RESET");
        control = UART_CTRL_RX_RST_MASK | UART_CTRL_TX_RST_MASK;
        axi.write(32'(UART_REG_CONTROL), control);
        
        @(posedge clk.clk);
        control = 0;
        axi.write(32'(UART_REG_CONTROL), control);

        @(posedge clk.clk);
        axi.read(32'(UART_REG_STATUS), status);
        if (status != (UART_STAT_TX_EMPTY_MASK | UART_STAT_RX_EMPTY_MASK)) begin
            error("QUEUE RESET FAILED", status[7:0]);
        end else begin
            display("QUEUE RESET OK", status[7:0]);
            pass_count++;
        end

    endtask

    task automatic helper_test_tx_full_queue();
        logic [31:0] status;
        logic [31:0] control = 0;
        logic [31:0] tx_data = 32'hBE;
        int timer = 0;
        int i = 0;
        
        control = UART_CTRL_TX_DISABLE_MASK;
        axi.write(32'(UART_REG_CONTROL), control);
        @(posedge clk.clk);
        axi.read(32'(UART_REG_STATUS), status);
        for (i = 0; i < 16; i++) begin
            if (!status[UART_STAT_RX_EMPTY_BIT]) begin
                error("RX NOT EMPTY AFTER DISABLE", status[7:0]);
                break;
            end
            
            if (status[UART_STAT_TX_FULL_BIT]) begin
                error("TX PREMATURLY FULL", 8'(i));
                break;
            end

            @(posedge clk.clk);
            axi.write(32'(UART_REG_TX_DATA), tx_data);
            @(posedge clk.clk);
            axi.read(32'(UART_REG_STATUS), status);
        end

        @(posedge clk.clk);
        axi.read(32'(UART_REG_STATUS), status);

        if (status[UART_STAT_TX_FULL_BIT]) begin
            display("TX FULL BIT OK", status[7:0]);
            pass_count++;
        end else
            error("TX FULL BIT NOT SET", status[7:0]);
        
        @(posedge clk.clk);
        control = 0;
        axi.write(32'(UART_REG_CONTROL), control);
        
        @(posedge clk.clk);
        axi.read(32'(UART_REG_STATUS), status);
        while (!status[UART_STAT_TX_EMPTY_BIT]) begin
            @(posedge clk.clk);
            axi.read(32'(UART_REG_STATUS), status);
            timer++;
            if (timer > TX_WAIT_TIMEOUT) begin
                error("TX EMPTY TIMEOUT", status[7:0]);
                break;
            end
        end
        if (timer <= TX_WAIT_TIMEOUT) begin
            display("TX EMPTY BIT OK", status[7:0]);
            pass_count++;
        end
    endtask

    task automatic helper_test_rx_full_queue();
        logic [31:0] status;
        logic [31:0] control = 0;
        logic [31:0] rx_data;
        int timer = 0;
        int i = 0;

        @(posedge clk.clk);
        axi.read(32'(UART_REG_STATUS), status);
        while (!status[UART_STAT_RX_FULL_BIT]) begin
            @(posedge clk.clk);
            axi.read(32'(UART_REG_STATUS), status);
            timer++;
            if (timer > RX_WAIT_TIMEOUT) begin
                error("RX FULL TIMEOUT", status[7:0]);
                break;
            end
        end
        if (timer <= RX_WAIT_TIMEOUT) begin
            display("RX FULL BIT OK", status[7:0]);
            pass_count++;
        end

        @(posedge clk.clk);
        axi.read(32'(UART_REG_STATUS), status);
        while (!status[UART_STAT_RX_EMPTY_BIT]) begin
            @(posedge clk.clk);
            axi.read(32'(UART_REG_STATUS), status);
            timer++;
            if (timer > RX_WAIT_TIMEOUT) begin
                error("RX EMPTY TIMEOUT", status[7:0]);
                break;
            end
        end
        if (timer <= RX_WAIT_TIMEOUT) begin
            display("RX EMPTY BIT OK", status[7:0]);
            pass_count++;
        end
    endtask

    task automatic test_irq();
        $display("IRQ TEST");
    endtask

endclass