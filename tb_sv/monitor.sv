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

                tr.addr = uart_reg_addr_e'(vif.araddr);
                if (tr.addr == UART_REG_RX_DATA || tr.addr == UART_REG_STATUS) begin
                    tr.data =vif.rdata[7:0];
                end else if (tr.addr == UART_REG_TX_DATA || tr.addr == UART_REG_CONTROL) begin
                    tr.data = vif.wdata[7:0];
                end

                tr.display("MONITOR");

                mon2scb_mbx.put(tr);
            end
        end

    endtask
endclass
