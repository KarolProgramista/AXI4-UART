typedef class transaction;

class axi_helper;
    virtual axi4_if.master vif;

    function new(virtual axi4_if.master vif);
        this.vif = vif;
        vif.araddr <= 32'b0;
        vif.arvalid <= 1'b0;
        vif.awaddr <= 32'b0;
        vif.awvalid <= 1'b0;
        vif.wdata <= 32'b0;
        vif.wstrb <= 4'b1111;
        vif.wvalid <= 1'b0;
        vif.rready <= 1'b0;
        vif.bready <= 1'b0;
    endfunction

    task write(input logic [31:0] addr, input logic [31:0] wdata);
        vif.awaddr <= addr;
        vif.awvalid <= 1'b1;
        vif.wdata <= wdata;
        vif.wvalid <= 1'b1;
        @(posedge vif.aclk);
        while (!(vif.awready && vif.wready)) begin
            @(posedge vif.aclk);
        end
        vif.awvalid <= 1'b0;
        vif.wvalid <= 1'b0;
    endtask

    task read(input logic [31:0] addr, output logic [31:0] rdata);
        vif.araddr <= addr;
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
