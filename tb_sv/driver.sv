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
        //TODO: Drive transaciton
    endtask

endclass
