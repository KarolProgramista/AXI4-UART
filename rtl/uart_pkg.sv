package uart_pkg;
    typedef enum logic[4:0] {
       UART_REG_TX_DATA = 5'h00,
       UART_REG_RX_DATA = 5'h04,
       UART_REG_STATUS = 5'h08,
       UART_REG_CONTROL = 5'h0C,
       UART_REG_BAUD_DIV = 5'h10
    } uart_reg_addr_e;
    
    localparam int UART_STAT_S              = 6;
    localparam int UART_STAT_TX_FULL_BIT    = 0;
    localparam int UART_STAT_TX_EMPTY_BIT   = 1;
    localparam int UART_STAT_RX_EMPTY_BIT   = 2;
    localparam int UART_STAT_RX_FULL_BIT    = 3;
    localparam int UART_STAT_FRAME_ERR_BIT  = 4;
    localparam int UART_STAT_OVERRUN_BIT    = 5;

    localparam int UART_CTRL_S                = 7;
    localparam int UART_CTRL_TX_PUSH_BIT        = 0;
    localparam int UART_CTRL_RX_POP_BIT   = 1;
    localparam int UART_CTRL_TX_EMPTY_IE      = 2; 
    localparam int UART_CTRL_RX_NEMPTY_IE     = 3;
    localparam int UART_CTRL_RX_FULL_IE       = 4;
    localparam int UART_CTRL_ERR_IE           = 5;
    localparam int UART_CTRL_RX_RST           = 6;
    localparam int UART_CTRL_TX_RST           = 7;

    localparam int DEFAULT_CTRL = 4'b0000;

endpackage : uart_pkg
