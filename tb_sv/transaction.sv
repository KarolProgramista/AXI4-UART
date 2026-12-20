import uart_pkg::*;

// TODO: Constrained randomization for control and address
class transaction;
    rand logic [7:0] data;
    rand uart_reg_addr_e addr;

    constraint addr_c { 
        addr inside { UART_REG_TX_DATA, UART_REG_RX_DATA, UART_REG_STATUS, UART_REG_CONTROL }; 
    }

    constraint op_dist_c {
        addr dist { UART_REG_TX_DATA := 4, UART_REG_RX_DATA := 4, UART_REG_STATUS := 1, UART_REG_CONTROL := 1 };
    }

    function void display (string tag);
        string op_type;

        unique case(addr)
            UART_REG_TX_DATA: op_type = "TX";
            UART_REG_RX_DATA: op_type = "RX";
            UART_REG_STATUS: op_type = "STATUS";
            UART_REG_CONTROL: op_type = "CONTROL";
            default: op_type = "UNKNOWN";
        endcase

        $display("[%0t][%s][%s] DATA=0x%0h",
            $time, tag, op_type, data);
    endfunction
endclass
