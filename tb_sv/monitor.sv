typedef class transaction;

class monitor;
    virtual axi4_if.monitor vif;
    mailbox #(transaction) mon2scb_mbx;

    function new(virtual axi4_if.monitor vif, mailbox #(transaction) mbx);
        this.vif = vif;
        this.mon2scb_mbx = mbx;
    endfunction

    task run();
        transaction tr;

        forever begin
            @(posedge vif.aclk);
            if (vif.rready || vif.wready) begin

                tr = new();

                //TODO: Collect transaction data from AXI4 if

                tr.display("MONITOR");

                mon2scb_mbx.put(tr);
            end
        end

    endtask
endclass
