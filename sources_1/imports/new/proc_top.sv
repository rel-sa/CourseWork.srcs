module proc_top #(
    parameter PROG_INIT_FILE = ""
)(
    input         clk,
    input         reset,
    input  [ 9:0] prog_addr,
    input  [31:0] prog_data,
    input         prog_we,
    input         bus_ready,
    input  [31:0] bus_rdata,
    output        bus_valid,
    output        bus_write,
    output [10:0] bus_addr,
    output [31:0] bus_wdata
);

localparam WORD_SIZE          = 32,
           WORD_ADDR          = $clog2(WORD_SIZE),
           RF_SIZE            = 16,
           RF_ADDR_SIZE       = $clog2(RF_SIZE),
           MEM_SIZE           = 1024,
           MEM_ADDR_SIZE      = $clog2(MEM_SIZE),
           PROG_MEM_SIZE      = 1024,
           PROG_MEM_ADDR_SIZE = $clog2(PROG_MEM_SIZE),
           CMD_SIZE           = 32,
           COP_SIZE           = 5,
           LIT_SIZE           = 23;

typedef enum logic [COP_SIZE - 1:0] {
    NOPE, // 0
    LTR,
    MTR,
    RTM,
    AND,
    JMPE,
    JMP  // 6
} COP_type;

logic [PROG_MEM_ADDR_SIZE - 1:0] pc;
logic [WORD_SIZE          - 1:0] reg_A;
logic [WORD_SIZE          - 1:0] reg_B;
logic [WORD_SIZE          - 1:0] new_reg_A;
logic [WORD_SIZE          - 1:0] new_reg_B;
logic [CMD_SIZE           - 1:0] RG_COM_DECODE;
logic [CMD_SIZE           - 1:0] RG_COM_EXECUTE;
logic [WORD_SIZE          - 1:0] RF     [0:RF_SIZE - 1];
logic                            valid_decode;
logic                            valid_execute;

logic [RF_ADDR_SIZE       - 1 : 0]  r1_decode;
logic [RF_ADDR_SIZE       - 1 : 0]  r2_decode;
logic [LIT_SIZE           - 1 : 0] lit_decode;
COP_type cop_decode;

logic [RF_ADDR_SIZE       - 1 : 0]   r1_execute;
logic [RF_ADDR_SIZE       - 1 : 0]   r2_execute;
logic [RF_ADDR_SIZE       - 1 : 0]   r3_execute;
logic [PROG_MEM_ADDR_SIZE - 1 : 0] addr_execute;
COP_type cop_execute;

logic fetch_en;
logic wait_bus;
logic jump_taken;

logic [WORD_SIZE    - 1:0] rf_data1;
logic [WORD_SIZE    - 1:0] rf_data2;
logic [WORD_SIZE    - 1:0] rf_wdata;
logic [RF_ADDR_SIZE - 1:0] rf_addr ;
logic                      rf_we   ;


assign cop_decode = COP_type'(RG_COM_DECODE[CMD_SIZE - 1                      -:      COP_SIZE]);
assign  r1_decode = RG_COM_DECODE[CMD_SIZE - 1 - COP_SIZE                     -:  RF_ADDR_SIZE] ;
assign  r2_decode = RG_COM_DECODE[CMD_SIZE - 1 - COP_SIZE -   RF_ADDR_SIZE    -:  RF_ADDR_SIZE] ;
assign lit_decode = RG_COM_DECODE[LIT_SIZE - 1                                 :             0] ;

assign  cop_execute = COP_type'(RG_COM_EXECUTE[CMD_SIZE - 1                   -:      COP_SIZE]);
assign   r1_execute = RG_COM_EXECUTE[CMD_SIZE - 1 - COP_SIZE                  -:  RF_ADDR_SIZE] ;
assign   r2_execute = RG_COM_EXECUTE[CMD_SIZE - 1 - COP_SIZE -   RF_ADDR_SIZE -:  RF_ADDR_SIZE] ;
assign   r3_execute = RG_COM_EXECUTE[CMD_SIZE - 1 - COP_SIZE - 2*RF_ADDR_SIZE -:  RF_ADDR_SIZE] ;
assign addr_execute = RG_COM_EXECUTE[PROG_MEM_ADDR_SIZE - 1                    :             0] ;
    
assign bus_valid = ((cop_execute == RTM) || (cop_execute == MTR)) & ~reset & valid_execute;
assign bus_write =  (cop_execute == RTM);
assign bus_addr  =   reg_A[10:0];
assign bus_wdata =   reg_B      ;
assign wait_bus  =   bus_valid & ~bus_ready;

assign jump_taken = valid_execute & ((cop_execute == JMP ) | 
                                    ((cop_execute == JMPE) & (reg_A == reg_B)));

assign fetch_en = ~reset & ~wait_bus & ~jump_taken;

assign rf_data1 = rf_we & (rf_addr == r1_decode) ? rf_wdata : RF[r1_decode];
assign rf_data2 = rf_we & (rf_addr == r2_decode) ? rf_wdata : RF[r2_decode];

sdp #(
    .RAM_W    (CMD_SIZE),       // размер слова
    .RAM_D    (PROG_MEM_SIZE),  // размер памяти (в кол-ве слов)
    .INIT_FILE(PROG_INIT_FILE),
    .INIT_ZERO(0)
) PROG (
    .clk  (clk),
    .addra(prog_addr), 
    .addrb(pc),
    .dina (prog_data),
    .wea  (prog_we),
    .enb  (fetch_en), // fetch stage
    .doutb(RG_COM_DECODE)
);

// Decode
always_comb begin
    new_reg_A = '0;
    new_reg_B = '0;
    case (cop_decode)
        LTR: new_reg_A = {9'b0, lit_decode};
        MTR: new_reg_A = rf_data1;
        RTM, AND, JMPE: begin
             new_reg_A = rf_data1;
             new_reg_B = rf_data2;
        end
        default: ;
    endcase
end

// Execute
always_comb begin
    rf_we    = 1'b0;
    rf_addr  = '0  ;
    rf_wdata = '0  ;
    if (valid_execute)
        case (cop_execute)
            LTR: begin
                rf_we    = 1'b1       ;
                rf_addr  = r1_execute ;
                rf_wdata = reg_A      ;
            end
            MTR: begin
                rf_we    = bus_valid & bus_ready ;
                rf_addr  = r2_execute            ;
                rf_wdata = bus_rdata             ;
            end
            AND: begin
                rf_we    = 1'b1          ;
                rf_addr  = r3_execute    ;
                rf_wdata = reg_A & reg_B ;
            end
            default: ;
        endcase
end

always_ff @(posedge clk)
    if (reset) begin
        pc             <= '0;
        valid_decode   <= 1'b0;
        valid_execute  <= 1'b0;
        RG_COM_EXECUTE <= '0;
        reg_A          <= '0;
        reg_B          <= '0;
    end else if (jump_taken) begin
        pc             <= addr_execute;
        valid_decode   <= 1'b0;
        valid_execute  <= 1'b0;
    end else if (!wait_bus) begin
        pc             <= pc + 1;
        valid_decode   <= fetch_en;
        valid_execute  <= valid_decode;
        if (valid_decode) begin
            RG_COM_EXECUTE <= RG_COM_DECODE;
            reg_A          <= new_reg_A;
            reg_B          <= new_reg_B;
        end
    end

always_ff @(posedge clk)
    if(reset)
        for (int i = 0; i < RF_SIZE; i = i + 1)
            RF[i] <= '0;
    else
        if (rf_we)
            RF[rf_addr] <= rf_wdata;

endmodule