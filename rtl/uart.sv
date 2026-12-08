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

    sync_fifo #(8, TX_DEPTH) tx_fifo 
        (.clk(clk), .reset_n(tx_reset_n), .data_in(tx_data), .we(tx_we), .advance(tx_advance), 
        .data_out(sending_word), .full(ctrl[UART_CTRL_TX_FULL_BIT]), .empty(ctrl[UART_CTRL_TX_EMPTY_BIT]));
    
    sync_fifo #(8, RX_DEPTH) rx_fifo 
        (.clk(clk), .reset_n(rx_reset_n), .data_in(rec_word), .we(rx_we), .advance(rx_advance), 
        .data_out(rx_data), .full(ctrl[UART_CTRL_RX_FULL_BIT]), .empty(ctrl[UART_CTRL_RX_EMPTY_BIT]));

    assign rx_reset_n = ~ctrl[UART_CTRL_RX_RST] & reset_n;
    assign tx_reset_n = ~ctrl[UART_CTRL_TX_RST] & reset_n;

    assign rx_advance = ctrl[UART_CTRL_RX_POP_BIT];
    assign tx_we = ctrl[UART_CTRL_TX_PUSH_BIT];

    // AR
    always_ff @(posedge clk or negedge reset_n) begin
        if (!reset_n) begin
            arready <= 0;
            r_handshake <= 0;
            read_reg_addr <= 0;
        end else begin
           if (arvalid && !arready) begin
               arready <= 1;
               read_reg_addr <= araddr;
           end else begin
               arready <= 0;
           end
        end
    end

    // R
    always_comb begin 
        if (!reset_n) begin
            rvalid = 0;
            rdata = 8'h0;
        end else begin
            rvalid = 1;
            case (read_reg_addr)
                UART_REG_TX: rdata = tx_data;
                UART_REG_RX: rdata = rx_data;
                UART_REG_STATUS: rdata = status;
                UART_REG_CTRL: rdata = ctrl;
                UART_REG_BAUD_DIV: rdata = baud_div;
                default: rdata = 8'h0;
            endcase
        end
    end

    // AW
    always_ff @(posedge clk or negedge reset_n) begin
        if (!reset_n) begin
            awready <= 0;
        end else begin
            if (awvalid && !awready) begin
                awready <= 1;
                write_reg_addr <= awaddr;
            end else begin
                awready <= 0;
            end
        end
    end

    // W
    always_comb begin
        if (!reset_n) begin
            wready = 0;
        end else begin
            wready = 1;
            case (write_reg_addr)
                UART_REG_TX: tx_data = wdata;
                UART_REG_RX: rx_data = wdata;
                UART_REG_STATUS: status = wdata;
                UART_REG_CTRL: ctrl = wdata;
                UART_REG_BAUD_DIV: baud_div = wdata;
                default: ;
            endcase
        end
    end
    

endmodule   
