`timescale 1ns / 1ps

module proc_top_tb;

reg         clk       = 1'b0;
reg         rst       = 1'b1;
reg  [ 9:0] prog_addr = '0;
reg  [31:0] prog_data = '0;
reg         prog_we   = 1'b0;

wire        bus_valid;
wire        bus_write;
wire        bus_ready;
wire [10:0] bus_addr;
wire [31:0] bus_wdata;
wire [31:0] bus_rdata;

always #5 clk = ~clk;

proc_top dut (
    .clk      (clk),
    .reset    (rst),
    .prog_addr(prog_addr),
    .prog_data(prog_data),
    .prog_we  (prog_we),
    .bus_valid(bus_valid),
    .bus_write(bus_write),
    .bus_ready(bus_ready),
    .bus_addr (bus_addr),
    .bus_wdata(bus_wdata),
    .bus_rdata(bus_rdata)
);

mem_bus mem (
    .clk      (clk),
    .rst      (rst),
    .bus_valid(bus_valid),
    .bus_write(bus_write),
    .bus_addr (bus_addr[9:0]),
    .bus_wdata(bus_wdata),
    .bus_ready(bus_ready),
    .bus_rdata(bus_rdata)
);

task automatic load_word(input [9:0] addr, input [31:0] word);
    @(negedge clk);
    prog_addr = addr;
    prog_data = word;
    prog_we   = 1'b1;
endtask

initial begin
    load_word( 0, 32'h0880_0003); // LTR  R1, 3
    load_word( 1, 32'h0900_00F0); // LTR  R2, 0xF0
    load_word( 2, 32'h1890_0000); // RTM  R1, R2
    load_word( 3, 32'h0A00_003C); // LTR  R4, 0x3C
    load_word( 4, 32'h1098_0000); // MTR  R1, R3
    load_word( 5, 32'h21A2_8000); // AND  R3, R4, R5
    load_word( 6, 32'h0B00_0030); // LTR  R6, 0x30
    load_word( 7, 32'h2AB0_0009); // JMPE R5, R6, 9
    load_word( 8, 32'h1880_0000); // RTM  R1, R0
    load_word( 9, 32'h0000_0000); // NOPE
    load_word(10, 32'h3000_000A); // JMP  10
    load_word(11, 32'h0000_0000); // Заполнение PROG, как в эмуляторе

    @(negedge clk);
    prog_we = 1'b0;
    rst     = 1'b0;

    repeat (40) @(negedge clk);

    if (mem.MEM.BRAM[3] !== 32'hF0 ||
        dut.RF[3]       !== 32'hF0 ||
        dut.RF[5]       !== 32'h30)
        $fatal(1, "MEM[3]=%h R3=%h R5=%h",
               mem.MEM.BRAM[3], dut.RF[3], dut.RF[5]);

    $display("PASS: MEM[3]=F0, R3=F0, R5=30");
    $finish;
end

endmodule