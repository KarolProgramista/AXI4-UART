typedef class transaction;

class driver;
    virtual axi4_if.master vif;

    mailbox #(transaction) gen2drv_mbx;

    function new(virtual axi4_if.master vif, mailbox #(transaction) mbx);
        this.vif = vif;
        this.gen2drv_mbx = mbx;
    endfunction

    task run();
        transaction tr;

        vif.araddr <= 32'b0;
        vif.arvalid <= 1'b0;
        vif.awaddr <= 32'b0;
        vif.awvalid <= 1'b0;
        vif.wdata <= 32'b0;
        vif.wstrb <= 4'b1111;
        vif.wvalid <= 1'b0;
        vif.rready <= 1'b0;
        vif.bready <= 1'b0;

        forever begin
            gen2drv_mbx.get(tr);
            drive_transaction(tr);
        end
    endtask

    task drive_transaction(transaction tr);
        @(posedge vif.aclk);
        #1;
        if (tr.addr == UART_REG_TX_DATA || tr.addr == UART_REG_CONTROL) begin

            write(tr);
        end else if (tr.addr == UART_REG_RX_DATA || tr.addr == UART_REG_STATUS) begin

        end
    endtask

    task wait_for_tx_nempty();
        @(posedge vif.aclk);
        while (vif.rdata[UART_STAT_TX_EMPTY_BIT]) begin
            @(posedge vif.aclk);
        end
    endtask

    task write(transaction tr);
        vif.awaddr <= 32'(tr.addr);
        vif.awvalid <= 1'b1;
        vif.wdata <= {24'b0, tr.data};
        vif.wvalid <= 1'b1;
        @(posedge vif.aclk);
        while (!(vif.awready && vif.wready)) begin
            @(posedge vif.aclk);
        end
        vif.awvalid <= 1'b0;
        vif.wvalid <= 1'b0;
    endtask

    task read(transaction tr, output logic [31:0] rdata);
        vif.araddr <= 32'(tr.addr);
        vif.arvalid <= 1'b1;
        @(posedge vif.aclk);
        while (!vif.arready) begin
            @(posedge vif.aclk);
        end
        vif.arvalid <= 1'b0;
        @(posedge vif.aclk);
        while (!vif.rvalid) begin
            @(posedge vif.aclk);
        end
        vif.rready <= 1'b1;
        @(posedge vif.aclk);
        rdata = vif.rdata;
        vif.rready <= 1'b0;
    endtask

endclass
