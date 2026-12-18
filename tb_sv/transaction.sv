import uart_pkg::*;

// TODO: Constrained randomization for control and address
class transaction;
    rand logic [7:0] tx;

    logic [7:0] rx;
    logic [7:0] status;
    logic [7:0] control;
    uart_reg_addr_e addr;

    function void display (string tag);
        string op_type;
        unique case(addr)
            UART_REG_TX_DATA: op_type = "TX";
            UART_REG_RX_DATA: op_type = "RX";
            UART_REG_STATUS: op_type = "STATUS";
            UART_REG_CONTROL: op_type = "CONTROL";
            default: op_type = "UNKNOWN";
        endcase

        $display("[%0t][%s][%s] TX=0x%0h | RX=0x%0h | STATUS=0x%0h | CONTROL=0x%0h",
            $time, tag, op_type, tx, rx, status, control);
    endfunction
endclass
