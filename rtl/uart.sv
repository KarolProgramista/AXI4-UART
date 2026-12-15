import uart_pkg::*;

module uart #(parameter int TX_DEPTH=16, parameter int RX_DEPTH=16)
            (axi4_if.slave cpu_if, output logic irq);

    
    logic [7:0] tx_data;
    logic [7:0] rx_data;
    logic [UART_STAT_S-1:0] status;
    logic [UART_CTRL_S-1:0] ctrl;
    logic [15:0] baud_div;
    uart_reg_addr_e read_reg_addr;
    uart_reg_addr_e write_reg_addr;

    logic [7:0] rec_word;
    logic [7:0] sending_word;

    logic tx_we, tx_advance;
    logic rx_we, rx_advance;

    logic rx_reset_n;
    logic tx_reset_n;

    logic [3:0] sampling_ctr;
    logic [15:0] baud_ctr;
    logic [15:0] sampling_baud_div;

    sync_fifo #(8, TX_DEPTH) tx_fifo 
        (.clk(cpu_if.aclk), .reset_n(tx_reset_n), .data_in(tx_data), .we(tx_we), .advance(tx_advance), 
        .data_out(sending_word), 
        .full(status[UART_STAT_TX_FULL_BIT]), .empty(status[UART_STAT_TX_EMPTY_BIT]));
    
    sync_fifo #(8, RX_DEPTH) rx_fifo 
        (.clk(cpu_if.aclk), .reset_n(rx_reset_n), .data_in(rec_word), .we(rx_we), .advance(rx_advance), 
        .data_out(rx_data), 
        .full(status[UART_STAT_RX_FULL_BIT]), .empty(status[UART_STAT_RX_EMPTY_BIT]));

    assign rx_reset_n = ~ctrl[UART_CTRL_RX_RST] & cpu_if.aresetn;
    assign tx_reset_n = ~ctrl[UART_CTRL_TX_RST] & cpu_if.aresetn;
    assign sampling_baud_div = baud_div/16'(UART_OVERSAMPLING_RATE);
    assign cpu_if.bvalid = cpu_if.aresetn ? 1 : 0;

    // AR
    always_ff @(posedge cpu_if.aclk or negedge cpu_if.aresetn) begin
        if (!cpu_if.aresetn) begin
            cpu_if.arready <= 0;
            read_reg_addr <= UART_REG_TX_DATA;
        end else begin
           if (cpu_if.arvalid && !cpu_if.arready) begin
               cpu_if.arready <= 1;
               read_reg_addr <= uart_reg_addr_e'(cpu_if.araddr);
           end else begin
               cpu_if.arready <= 0;
           end
        end
    end

    // R
    always_comb begin 
        if (!cpu_if.aresetn) begin
            cpu_if.rvalid = 0;
            cpu_if.rdata = 32'h0;
        end else begin
            cpu_if.rvalid = 1;
            unique case (read_reg_addr)
                UART_REG_TX_DATA: cpu_if.rdata = 32'(tx_data);
                UART_REG_RX_DATA: cpu_if.rdata = 32'(rx_data);
                UART_REG_STATUS: cpu_if.rdata = 32'(status);
                UART_REG_CONTROL: cpu_if.rdata = 32'(ctrl);
                UART_REG_BAUD_DIV: cpu_if.rdata = 32'(baud_div);
                default: cpu_if.rdata = 32'h0;
            endcase
        end
    end

    // AW
    always_ff @(posedge cpu_if.aclk or negedge cpu_if.aresetn) begin
        if (!cpu_if.aresetn) begin
            cpu_if.awready <= 0;
            write_reg_addr <= UART_REG_TX_DATA;
        end else begin
            if (cpu_if.awvalid && !cpu_if.awready) begin
                cpu_if.awready <= 1;
                write_reg_addr <= uart_reg_addr_e'(cpu_if.awaddr);
            end else begin
                cpu_if.awready <= 0;
            end
        end
    end

    // W
    always_ff @(posedge cpu_if.aclk or negedge cpu_if.aresetn) begin
        if (!cpu_if.aresetn) begin
            cpu_if.wready <= 0;
            ctrl <= DEFAULT_CTRL;
        end else begin
            if (cpu_if.wvalid && !cpu_if.wready) begin
                cpu_if.wready <= 1;
                unique case (write_reg_addr)
                UART_REG_TX_DATA: tx_data <= 8'(decode_wdata(tx_data));
                UART_REG_RX_DATA: ; // RX data register is read-only, no write operation
                UART_REG_STATUS: ; // Status register is read-only, no write operation
                UART_REG_CONTROL: ctrl <= UART_CTRL_S'(decode_wdata(ctrl));
                UART_REG_BAUD_DIV: baud_div <= 16'(decode_wdata(baud_div, .len(8'h2)));
                default: ;
                endcase
            end
            else begin
                cpu_if.wready <= 0;
            end
        end
    end

    // CONTROL
    always_ff @(posedge cpu_if.aclk or negedge cpu_if.aresetn) begin
        if (!cpu_if.aresetn) begin
            tx_advance <= 0;
            rx_advance <= 0;
        end else begin
            if (cpu_if.wvalid && !cpu_if.wready && write_reg_addr == UART_REG_CONTROL) begin
                if (!tx_advance)
                    tx_advance <= ctrl[UART_CTRL_TX_PUSH_BIT];
                else
                    tx_advance <= 0;
                
                if (!rx_advance)
                    rx_advance <= ctrl[UART_CTRL_RX_POP_BIT];
                else
                    rx_advance <= 0;
            end else begin
                tx_advance <= 0;
                rx_advance <= 0;
            end

            if (!irq) begin
                if (ctrl[UART_CTRL_TX_EMPTY_IE] && status[UART_STAT_TX_EMPTY_BIT])
                    irq <= 1;
                else if (ctrl[UART_CTRL_RX_NEMPTY_IE] && !status[UART_STAT_RX_EMPTY_BIT])
                    irq <= 1;
                else if (ctrl[UART_CTRL_RX_FULL_IE] && status[UART_STAT_RX_FULL_BIT])
                    irq <= 1;
                else if (ctrl[UART_CTRL_ERR_IE] && (status[UART_STAT_FRAME_ERR_BIT] || status[UART_STAT_OVERRUN_BIT]))
                    irq <= 1;

            end else
                irq <= 0;
        end
    end

    function automatic logic [31:0] decode_wdata(input logic [31:0] value, input logic [7:0] len = 8'h1);
        logic [31:0] decoded_wdata;
        decoded_wdata = 32'h0;
            
        if (cpu_if.wstrb[0] && len >= 8'h1)
            decoded_wdata[7:0] = cpu_if.wdata[7:0];
        else 
            decoded_wdata[7:0] = value[7:0];
        if (cpu_if.wstrb[1] && len >= 8'h2)
            decoded_wdata[15:8] = cpu_if.wdata[15:8];
        else
            decoded_wdata[15:8] = value[15:8];
        if (cpu_if.wstrb[2] && len >= 8'h3)
            decoded_wdata[23:16] = cpu_if.wdata[23:16];
        else
            decoded_wdata[23:16] = value[23:16];
        if (cpu_if.wstrb[3] && len >= 8'h4)
            decoded_wdata[31:24] = cpu_if.wdata[31:24];
        else
            decoded_wdata[31:24] = value[31:24];
        return decoded_wdata;
    endfunction    

endmodule   
