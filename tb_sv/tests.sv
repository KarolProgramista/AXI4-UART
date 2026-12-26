import uart_pkg::*;

class tests;
    axi_helper axi;
    virtual clk_if clk;
    virtual irq_if irq;

    localparam int VERBOSE = 1;
    localparam int QUEUE_DEPTH = 16;
    localparam int RX_WAIT_TIMEOUT =  10000;
    localparam int TX_WAIT_TIMEOUT =  1000;
    localparam int IRQ_WAIT_TIMEOUT = 10000;

    int pass_count = 0;
    int fail_count = 0;
    int total_pass = 0;
    int total_fail = 0;

    localparam int d_count = 50;
    logic [7:0] data_queue [d_count];

    
    logic [7:0] ref_queue [$];

    function new(axi_helper axi, virtual clk_if clk, virtual irq_if irq);
        this.axi = axi;
        this.clk = clk;
        this.irq = irq;

        for (int i = 0; i < d_count; i++) begin
            data_queue[i] = 8'($urandom());
        end
    endfunction

    function automatic void error(string msg, logic [7:0] data);
        $display("[%0t][%s] DATA=0x%0h",
            $time, msg, data);
        fail_count++;
    endfunction

    function automatic void ok(string msg, logic [7:0] data);
        display(msg, data);
        pass_count++;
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
                ok("RX POP MATCH", rx_data[7:0]);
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
            ok("AFTER IN/OUT STATUS OK", status[7:0]);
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
            ok("QUEUE RESET OK", status[7:0]);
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
            tx_data = i;
            axi.write(32'(UART_REG_TX_DATA), tx_data);
            @(posedge clk.clk);
            axi.read(32'(UART_REG_STATUS), status);
        end

        @(posedge clk.clk);
        axi.read(32'(UART_REG_STATUS), status);

        if (status[UART_STAT_TX_FULL_BIT]) begin
            ok("TX FULL BIT OK", status[7:0]);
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
            ok("TX EMPTY BIT OK", status[7:0]);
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
            ok("RX FULL BIT OK", status[7:0]);
        end

        @(posedge clk.clk);
        axi.read(32'(UART_REG_STATUS), status);
        for (i=0; i < 16; i++) begin
            if (status[UART_STAT_RX_EMPTY_BIT]) begin
                error("RX PREMATURLY EMPTY", 8'(i));
                break;
            end
            
            axi.read(32'(UART_REG_RX_DATA), rx_data);
            if (rx_data !== i)
                mismatch("RX DATA MISMATCH", 8'(i), 8'(rx_data));

            axi.read(32'(UART_REG_STATUS), status);
        end
        if (i==16 && status[UART_STAT_RX_EMPTY_BIT]) begin
            ok("RX EMPTY BIT OK", status[7:0]);
        end else if (!status[UART_STAT_RX_EMPTY_BIT])
            error("RX EMPTY BIT FAIL", status[7:0]);
    endtask

    task automatic test_irq();
        logic [31:0] control = 0;

        control = UART_CTRL_RX_RST_MASK | UART_CTRL_TX_RST_MASK;
        axi.write(32'(UART_REG_CONTROL), control);
        @(posedge clk.clk);
        control = 0;
        axi.write(32'(UART_REG_CONTROL), control);

        helper_test_fifo_irq();
        @(posedge clk.clk);
        helper_test_error_irq();
    endtask

    task automatic helper_test_fifo_irq();
        int all_ie = UART_CTRL_TX_EMPTY_IE_MASK | 
                        UART_CTRL_RX_NEMPTY_IE_MASK |
                        UART_CTRL_RX_FULL_IE_MASK;
        display_subtitle("FIFO IRQ TEST");

        axi.write(32'(UART_REG_CONTROL), 0);
        @(posedge clk.clk);
        if (irq.irq !== 1'b0)
            error("NO IE IRQ SET FAIL", 8'(irq.irq));
        else 
            ok("NO IE IRQ OK", 8'(irq.irq));

        @(posedge clk.clk);
        helper_test_tx_empty_irq();

        @(posedge clk.clk);
        helper_test_rx_nempty_irq();
        
        @(posedge clk.clk);
        helper_test_rx_full_irq();
    endtask

    task automatic helper_test_tx_empty_irq();
        int all_ie = UART_CTRL_TX_EMPTY_IE_MASK | 
                UART_CTRL_RX_NEMPTY_IE_MASK |
                UART_CTRL_RX_FULL_IE_MASK;

        logic [31:0] status;
        
        axi.write(32'(UART_REG_CONTROL), UART_CTRL_TX_EMPTY_IE_MASK);
        @(posedge clk.clk);
        axi.read(32'(UART_REG_STATUS), status);
        if (irq.irq !== 1'b1)
            error("TX EMPTY IRQ FAIL", 8'(status));
        else
            ok("TX EMPTY IRQ OK", 8'(status));

        @(posedge clk.clk);
        axi.write(32'(UART_REG_CONTROL), all_ie & ~UART_CTRL_TX_EMPTY_IE_MASK);
        @(posedge clk.clk);
        axi.read(32'(UART_REG_STATUS), status);
        if (irq.irq !== 1'b0)
            error("TX EMPTY IRQ COMP CHECK FAIL", 8'(status));
        else
            ok("TX EMPTY IRQ COMP CHECK  OK", 8'(status));
    endtask

    task automatic helper_test_rx_nempty_irq();
        int all_ie = UART_CTRL_TX_EMPTY_IE_MASK | 
        UART_CTRL_RX_NEMPTY_IE_MASK |
        UART_CTRL_RX_FULL_IE_MASK;
        logic [31:0] status;
        logic [31:0] rx_data;

        axi.write(32'(UART_REG_CONTROL), UART_CTRL_RX_NEMPTY_IE_MASK);
        @(posedge clk.clk);
        axi.write(32'(UART_REG_TX_DATA), 32'hBE);
        axi.read(32'(UART_REG_STATUS), status);
        while (status[UART_STAT_RX_EMPTY_BIT]) begin
            @(posedge clk.clk);
            axi.read(32'(UART_REG_STATUS), status);
        end

        if (irq.irq !== 1'b1)
            error("RX NEMPTY IRQ FAIL", 8'(status));
        else
            ok("RX NEMPTY IRQ OK", 8'(status));

        @(posedge clk.clk);
        axi.write(32'(UART_REG_CONTROL), all_ie & ~(UART_CTRL_RX_NEMPTY_IE_MASK | UART_CTRL_TX_EMPTY_IE_MASK));
        @(posedge clk.clk);
        if (irq.irq !== 1'b0)
            error("RX NEMPTY IRQ COMP CHECK FAIL", 8'(status));
        else
            ok("RX NEMPTY IRQ COMP CHECK  OK", 8'(status));

        axi.read(32'(UART_REG_RX_DATA), rx_data);
        axi.write(32'(UART_REG_CONTROL), UART_CTRL_RX_NEMPTY_IE_MASK);
        @(posedge clk.clk);
        if (irq.irq !== 1'b0)
            error("RX NEMPTY IRQ AFTER READ FAIL", 8'(status));
        else
            ok("RX NEMPTY IRQ AFTER READ OK", 8'(status));
    endtask

    task automatic helper_test_rx_full_irq();
        int all_ie = UART_CTRL_TX_EMPTY_IE_MASK | 
                UART_CTRL_RX_NEMPTY_IE_MASK |
                UART_CTRL_RX_FULL_IE_MASK;
        logic [31:0] status;
        logic [31:0] rx_data;

        axi.write(32'(UART_REG_CONTROL), UART_CTRL_RX_FULL_IE_MASK);
        @(posedge clk.clk);
        
        axi.read(32'(UART_REG_STATUS), status);
        while (!status[UART_STAT_TX_FULL_BIT]) begin
            axi.write(32'(UART_REG_TX_DATA), 32'hBE);
            @(posedge clk.clk);
            axi.read(32'(UART_REG_STATUS), status);
        end

        while (!status[UART_STAT_RX_FULL_BIT]) begin
            @(posedge clk.clk);
            axi.read(32'(UART_REG_STATUS), status);
        end

        if (irq.irq !== 1'b1)
            error("RX FULL IRQ FAIL", 8'(status));
        else
            ok("RX FULL IRQ OK", 8'(status));

        @(posedge clk.clk);
        axi.write(32'(UART_REG_CONTROL), 0);
        @(posedge clk.clk);
        if (irq.irq !== 1'b0)
            error("RX FULL IRQ COMP CHECK FAIL", 8'(status));
        else
            ok("RX FULL IRQ COMP CHECK  OK", 8'(status));

        axi.write(32'(UART_REG_CONTROL), UART_CTRL_RX_FULL_IE_MASK);
        axi.read(32'(UART_REG_RX_DATA), rx_data);
        @(posedge clk.clk);
        @(posedge clk.clk);
        if (irq.irq !== 1'b0)
            error("RX FULL IRQ AFTER READ FAIL", 8'(status));
        else
            ok("RX FULL IRQ AFTER READ OK", 8'(status));
    endtask

    task automatic helper_test_error_irq();
        logic [31:0] status;
        logic [31:0] rx_data;
        int timer;

        display_subtitle("ERROR IRQ TEST");

        axi.write(32'(UART_REG_CONTROL), UART_CTRL_ERR_IE_MASK);

        if(irq.irq !== 1'b0)
            error("EMPTY RX OVERRUN IRQ FAIL", 8'(status));

        @(posedge clk.clk);
        axi.read(32'(UART_REG_STATUS), status);
        while (!status[UART_STAT_TX_FULL_BIT]) begin
            @(negedge clk.clk);
            axi.write(32'(UART_REG_TX_DATA), 32'hBE);

            @(posedge clk.clk);
            axi.read(32'(UART_REG_STATUS), status);
        end

        if(irq.irq !== 1'b0)
            error("AFTER WRITE OVERRUN IRQ FAIL", 8'(status));

        @(posedge clk.clk);
        axi.read(32'(UART_REG_STATUS), status);
        while(!status[UART_STAT_RX_FULL_BIT]) begin
            @(posedge clk.clk);
            axi.read(32'(UART_REG_STATUS), status);
        end

        if(irq.irq !== 1'b0)
            error("RX FULL IRQ FAIL", 8'(status));

        @(posedge clk.clk);
        axi.write(32'(UART_REG_TX_DATA), 32'hBE);
        timer = 0;
        while(!irq.irq && timer < IRQ_WAIT_TIMEOUT) begin
            @(posedge clk.clk);
            timer++;
        end
        axi.read(32'(UART_REG_STATUS), status);
        if(timer >= IRQ_WAIT_TIMEOUT)
            error("OVERRUN ERROR IRQ TIMEOUT", 8'(status));
        else
            ok("OVERRUN ERROR IRQ RECEIVED", 8'(status));

        if(!status[UART_STAT_OVERRUN_BIT])
            error("OVERRUN ERROR IRQ STATUS FAIL", 8'(status));
        else
            ok("OVERRUN ERROR IRQ STATUS OK", 8'(status));
    endtask

endclass