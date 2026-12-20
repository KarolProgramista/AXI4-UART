/* verilator lint_off WIDTHTRUNC */
typedef class transaction;

class scoreboard;
    mailbox #(transaction) mon2scb_mbx;

    localparam int Q_DEPTH = 16;

    logic [7:0] ref_tx_q[$];
    logic [7:0] ref_rx_q[$];
    logic [7:0] ref_ctrl = 8'h00;

    int match_count = 0;
    int error_count = 0;
    int rc = 0;

    function int push_tx(logic [7:0] data, transaction t);
        if (ref_tx_q.size() < Q_DEPTH) begin
            ref_tx_q.push_back(data);
            return 0;
        end
        //TODO: Check for correct STATUS and IRQ
        return -1;
    endfunction

    function int push_rx(logic [7:0] data, transaction t);
        if (ref_rx_q.size() < Q_DEPTH) begin
            ref_rx_q.push_back(data);
            return 0;
        end
        //TODO: Check for correct STATUS and IRQ
        return -1;
    endfunction

    function int pop_tx(transaction t);
        if (ref_tx_q.size() > 0) begin
            ref_tx_q.pop_front();
            return 0;
        end
        //TODO: Check for correct STATUS and IRQ
        return -1;
    endfunction

    function int pop_rx(transaction t);
        if (ref_rx_q.size() > 0) begin
            ref_rx_q.pop_front();
            return 0;
        end
        //TODO: Check for correct STATUS and IRQ
        return -1;
    endfunction

    function new(mailbox #(transaction) mbx);
        this.mon2scb_mbx = mbx;
        ref_tx_q = {};
        ref_rx_q = {};
    endfunction

    task run();
        transaction tr;

        forever begin
            mon2scb_mbx.get(tr);
            tr.display("[SCOREBOARD]");
        end
    endtask

endclass
