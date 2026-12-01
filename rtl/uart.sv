import uart_pkg::*;

module uart #(parameter int TX_DEPTH=16, parameter int RX_DEPTH=16)
            (axi4_if.slave cpu_if, output logic irq);

    logic [UART_STAT_S:0] status;
    logic [UART_CTRL_S:0] ctrl;

    logic [7:0] rec_word;

    
endmodule   
