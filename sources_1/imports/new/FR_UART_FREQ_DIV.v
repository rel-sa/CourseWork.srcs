module FR_UART_FREQ_DIV (
    input             RST,
    input             CLK,
    input             RESTART,
    input      [15:0] DIV,
    output reg        UART_CE
);

reg [15:0] CNT;

wire LAST;

assign LAST = (CNT == DIV - 16'd1);

always @(posedge CLK)
    if (RST) begin
        CNT     <= 0;
        UART_CE <= 0;
    end else if (RESTART) begin
        CNT     <= 0;
        UART_CE <= 0;
    end else begin
        CNT     <= LAST ? 0 : CNT + 1'b1;
        UART_CE <= LAST ;
    end
        
endmodule
