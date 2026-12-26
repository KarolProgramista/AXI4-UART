import uart_pkg::*;

module uart #(parameter int TX_DEPTH=16, parameter int RX_DEPTH=16)
            (axi4_if.slave cpu_if, output logic irq, output logic tx, input logic rx);
    logic [7:0] tx_data;
    logic [7:0] rx_data;
    logic [UART_STAT_S-1:0] status;
    logic [UART_CTRL_S-1:0] ctrl;
    logic [15:0] baud_div;
    uart_reg_addr_e read_reg_addr;
    uart_reg_addr_e write_reg_addr;

    logic status_tx_full;
    logic status_tx_empty;
    logic status_rx_full;
    logic status_rx_empty;
    logic status_frame_err;
    logic status_overrun;

    logic [7:0] rec_word;
    logic [7:0] sending_word;

    logic tx_we, tx_advance;
    logic rx_we, rx_advance;

    logic rx_reset_n;
    logic tx_reset_n;

    logic [3:0] rx_sampling_ctr;
    logic [3:0] rx_bit_ctr;
    logic [15:0] rx_baud_ctr;
    logic [15:0] rx_sampling_baud_div;

    logic rx_busy;
    logic rx_start;
    logic rx_sync1;
    logic rx_sync2;

    logic tx_busy;
    logic [3:0] tx_bit_ctr;
    logic [15:0] tx_baud_ctr;

    logic loaded_address;

    sync_fifo #(8, TX_DEPTH) tx_fifo 
        (.clk(cpu_if.aclk), .reset_n(tx_reset_n), .data_in(tx_data), .we(tx_we), .advance(tx_advance), 
        .data_out(sending_word), 
        .full(status_tx_full), .empty(status_tx_empty));
    
    sync_fifo #(8, RX_DEPTH) rx_fifo 
        (.clk(cpu_if.aclk), .reset_n(rx_reset_n), .data_in(rec_word), .we(rx_we), .advance(rx_advance), 
        .data_out(rx_data), 
        .full(status_rx_full), .empty(status_rx_empty));

    assign rx_reset_n = ~ctrl[UART_CTRL_RX_RST] & cpu_if.aresetn;
    assign tx_reset_n = ~ctrl[UART_CTRL_TX_RST] & cpu_if.aresetn;
    assign rx_sampling_baud_div = baud_div/16'(UART_OVERSAMPLING_RATE);
    assign cpu_if.rresp = 2'b00;

    assign irq = cpu_if.aresetn ? (ctrl[UART_CTRL_TX_EMPTY_IE] && status_tx_empty) ||
                 (ctrl[UART_CTRL_RX_NEMPTY_IE] && !status_rx_empty) ||
                 (ctrl[UART_CTRL_RX_FULL_IE] && status_rx_full) ||
                 (ctrl[UART_CTRL_ERR_IE] && (status_frame_err || status_overrun)) 
                 : 1'b0;

    assign status[UART_STAT_TX_FULL_BIT] = status_tx_full;
    assign status[UART_STAT_TX_EMPTY_BIT] = status_tx_empty;
    assign status[UART_STAT_RX_FULL_BIT] = status_rx_full;
    assign status[UART_STAT_RX_EMPTY_BIT] = status_rx_empty;
    assign status[UART_STAT_FRAME_ERR_BIT] = status_frame_err;
    assign status[UART_STAT_OVERRUN_BIT] = status_overrun;

    always_ff @(posedge cpu_if.aclk or negedge cpu_if.aresetn) begin
        if (!cpu_if.aresetn) begin
            rx_sync1 <= 1'b1;
            rx_sync2 <= 1'b1;
        end else begin
            rx_sync1 <= rx;
            rx_sync2 <= rx_sync1;
        end
    end

    always_ff @(posedge cpu_if.aclk or negedge cpu_if.aresetn) begin
        if (!cpu_if.aresetn) begin
            rx_busy <= 0;
            rx_baud_ctr <= 16'h0;
            rx_bit_ctr <= 4'h0;
            rx_sampling_ctr <= 4'h0;
            rec_word <= 8'h00;
            rx_start <= 0;
            rx_we <= 0;
        end else begin
            if (!rx_busy && !rx_sync2) begin
                rx_busy <= 1;
                rx_start <= 1;
                rx_baud_ctr <= 16'h0;
                rx_bit_ctr <= 4'h0;
                rx_sampling_ctr <= 4'h0;
                rec_word <= 8'h00;
                rx_we <= 0;
            end else if (rx_busy) begin
                if (rx_start && rx_sampling_ctr == 4'(UART_OVERSAMPLING_RATE/2 - 1)) begin
                    if (rx_sync2)
                        rx_busy <= 0;
                    else begin
                        rx_sampling_ctr <= 4'h0;
                        rx_baud_ctr <= 16'h0;
                        rx_start <= 0;
                    end
                end else if (rx_sampling_ctr == 4'(UART_OVERSAMPLING_RATE - 1)) begin
                    if (rx_bit_ctr == 4'h8) begin
                        rx_busy <= 0;
                        if (rx) begin
                            status_frame_err <= 0;
                            if (status_rx_full || ctrl[UART_CTRL_RX_DISABLE])
                                status_overrun <= 1;
                            else begin
                                status_overrun <= 0;
                                rx_we <= 1;
                            end
                        end else
                            status_frame_err <= 1;
                    end else begin
                        rx_sampling_ctr <= 4'h0;
                        rx_bit_ctr <= rx_bit_ctr + 1;
                        rec_word[3'(rx_bit_ctr)] <= rx_sync2;
                    end
                end else if (rx_baud_ctr == rx_sampling_baud_div - 1) begin
                    rx_baud_ctr <= 16'h0;
                    rx_sampling_ctr <= rx_sampling_ctr + 1; 
                end else begin
                    rx_baud_ctr <= rx_baud_ctr + 1;
                end
            end else begin
                rx_we <= 0;
            end

        end
    end

    always_ff @(posedge cpu_if.aclk or negedge cpu_if.aresetn) begin
        if (!cpu_if.aresetn) begin
            tx_advance <= 0;
            tx_busy <= 0;
            tx_bit_ctr <= 4'h0;
            tx_baud_ctr <= 16'h0;
            tx <= 1;
        end else begin
            if (!tx_busy && !status_tx_empty && !ctrl[UART_CTRL_TX_DISABLE]) begin
                tx_busy <= 1;
                tx_baud_ctr <= 16'h0;
                tx_bit_ctr <= 4'h0;
                tx <= 0;
                tx_advance <= 0;
            end else if (tx_busy) begin
                if (tx_baud_ctr == baud_div - 1) begin
                    tx_baud_ctr <= 16'h0;
                    tx_bit_ctr <= tx_bit_ctr + 1;
                    if (tx_bit_ctr == 4'h8) begin
                        tx <= 1;
                        tx_advance <= 1;
                    end else if (tx_bit_ctr > 4'h8) begin
                        tx_busy <= 0;
                        tx_advance <= 0;
                    end else begin
                        tx_advance <= 0;
                        tx <= sending_word[3'(tx_bit_ctr)];
                    end
                end else begin
                    tx_baud_ctr <= tx_baud_ctr + 1;
                    tx_advance <= 0;
                end
            end else begin
                tx_advance <= 0;
            end
        end
    end

    // AR
    always_ff @(posedge cpu_if.aclk or negedge cpu_if.aresetn) begin
        if (!cpu_if.aresetn) begin
            cpu_if.arready <= 0;
            read_reg_addr <= UART_REG_TX_DATA;
            loaded_address <= 0;
            rx_advance <= 0;
        end else begin
           if (cpu_if.arvalid && !cpu_if.arready) begin
               cpu_if.arready <= 1;
               read_reg_addr <= uart_reg_addr_e'(cpu_if.araddr);
               if (uart_reg_addr_e'(cpu_if.araddr) == UART_REG_RX_DATA) begin
                   loaded_address <= 1;
               end
           end else begin
               cpu_if.arready <= 0;
           end

            if (loaded_address && cpu_if.rready && !rx_advance) begin
               rx_advance <= 1;
               loaded_address <= 0;
            end else begin
                rx_advance <= 0;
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
            tx_we <= 0;
            baud_div <= 16'd16;
        end else begin
            if (cpu_if.wvalid && !cpu_if.wready) begin
                cpu_if.wready <= 1;
                cpu_if.bvalid <= 1;
                cpu_if.bresp <= 2'b00;
                
                tx_we <= 0;
                if (cpu_if.awvalid && !cpu_if.awready) begin
                    unique case (uart_reg_addr_e'(cpu_if.awaddr))
                    UART_REG_TX_DATA: begin
                        tx_data <= 8'(decode_wdata(tx_data));
                        tx_we <= 1;
                    end
                    UART_REG_CONTROL: ctrl <= UART_CTRL_S'(decode_wdata(ctrl));
                    UART_REG_BAUD_DIV: baud_div <= 16'(decode_wdata(baud_div, .len(8'h2))); 
                    default: cpu_if.bresp <= 2'b10;
                    endcase
                end else begin
                    unique case (write_reg_addr)
                    UART_REG_TX_DATA: begin
                        tx_data <= 8'(decode_wdata(tx_data));
                        tx_we <= 1;
                    end
                    UART_REG_CONTROL: ctrl <= UART_CTRL_S'(decode_wdata(ctrl));
                    UART_REG_BAUD_DIV: baud_div <= 16'(decode_wdata(baud_div, .len(8'h2))); 
                    default: cpu_if.bresp <= 2'b10;
                    endcase
                end
            end else begin
                cpu_if.wready <= 0;
                cpu_if.bvalid <= 0;
                tx_we <= 0;
            end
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
