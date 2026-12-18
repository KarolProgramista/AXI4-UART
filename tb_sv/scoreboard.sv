/* verilator lint_off WIDTHTRUNC */
typedef class transaction;

class scoreboard;
    mailbox #(transaction) mon2scb_mbx;

    localparam int Q_DEPTH = 16;

    logic [7:0] ref_tx_q[$];
    logic [7:0] ref_rx_q[$];
    logic [7:0] ref_ctrl;

    int match_count = 0;
    int error_count = 0;

    function void push_tx(logic [7:0] data);
        if (ref_tx_q.size() < Q_DEPTH)
            ref_tx_q.push_back(data);
        //TODO: Check for correct STATUS and IRQ
    endfunction

    function void push_rx(logic [7:0] data);
        if (ref_rx_q.size() < Q_DEPTH)
            ref_rx_q.push_back(data);
        //TODO: Check for correct STATUS and IRQ
    endfunction

    function void pop_tx();
        if (ref_tx_q.size() > 0)
            ref_tx_q.pop_front();
        //TODO: Check for correct STATUS and IRQ
    endfunction

    function void pop_rx();
        if (ref_rx_q.size() > 0)
            ref_rx_q.pop_front();
        //TODO: Check for correct STATUS and IRQ
    endfunction

    function new(mailbox #(transaction) mbx);
        this.mon2scb_mbx = mbx;
    endfunction

    task run();
        transaction tr;

        forever begin
            mon2scb_mbx.get(tr);
            tr.display("[SCOREBOARD]");
        end
    endtask

endclass
