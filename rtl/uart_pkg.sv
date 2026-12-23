package uart_pkg;
    typedef enum logic[4:0] {
       UART_REG_TX_DATA = 5'h00,
       UART_REG_RX_DATA = 5'h04,
       UART_REG_STATUS = 5'h08,
       UART_REG_CONTROL = 5'h0C,
       UART_REG_BAUD_DIV = 5'h10
    } uart_reg_addr_e;
    
    localparam int UART_STAT_S              = 8;
    localparam int UART_STAT_TX_FULL_BIT    = 0;
    localparam int UART_STAT_TX_EMPTY_BIT   = 1;
    localparam int UART_STAT_RX_EMPTY_BIT   = 2;
    localparam int UART_STAT_RX_FULL_BIT    = 3;
    localparam int UART_STAT_FRAME_ERR_BIT  = 4;
    localparam int UART_STAT_OVERRUN_BIT    = 5;

    localparam int UART_STAT_TX_FULL_MASK = 1 << UART_STAT_TX_FULL_BIT;
    localparam int UART_STAT_TX_EMPTY_MASK = 1 << UART_STAT_TX_EMPTY_BIT;
    localparam int UART_STAT_RX_EMPTY_MASK = 1 << UART_STAT_RX_EMPTY_BIT;
    localparam int UART_STAT_RX_FULL_MASK = 1 << UART_STAT_RX_FULL_BIT;
    localparam int UART_STAT_FRAME_ERR_MASK = 1 << UART_STAT_FRAME_ERR_BIT;
    localparam int UART_STAT_OVERRUN_MASK = 1 << UART_STAT_OVERRUN_BIT;

    localparam int UART_CTRL_S                = 8;
    localparam int UART_CTRL_TX_EMPTY_IE      = 0; 
    localparam int UART_CTRL_RX_NEMPTY_IE     = 1;
    localparam int UART_CTRL_RX_FULL_IE       = 2;
    localparam int UART_CTRL_ERR_IE           = 3;
    localparam int UART_CTRL_RX_RST           = 4;
    localparam int UART_CTRL_TX_RST           = 5;
    localparam int UART_CTRL_TX_DISABLE       = 6;
    localparam int UART_CTRL_RX_DISABLE       = 7;

    localparam int UART_CTRL_TX_EMPTY_IE_MASK = 
        1 << UART_CTRL_TX_EMPTY_IE;
    localparam int UART_CTRL_RX_NEMPTY_IE_MASK = 
        1 << UART_CTRL_RX_NEMPTY_IE;
    localparam int UART_CTRL_RX_FULL_IE_MASK = 
        1 << UART_CTRL_RX_FULL_IE;
    localparam int UART_CTRL_ERR_IE_MASK = 
        1 << UART_CTRL_ERR_IE;
    localparam int UART_CTRL_RX_RST_MASK = 
        1 << UART_CTRL_RX_RST;
    localparam int UART_CTRL_TX_RST_MASK = 
        1 << UART_CTRL_TX_RST;
    localparam int UART_CTRL_TX_DISABLE_MASK = 
        1 << UART_CTRL_TX_DISABLE;
    localparam int UART_CTRL_RX_DISABLE_MASK = 
        1 << UART_CTRL_RX_DISABLE;

    localparam logic [UART_CTRL_S-1:0] DEFAULT_CTRL = 8'h00;

    localparam int UART_OVERSAMPLING_RATE = 16;

endpackage : uart_pkg
