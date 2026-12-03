`timescale 1ns / 1ps

module system_top_tb;

localparam BIT_19200  = 52_083;
localparam BIT_115200 =  8_681;

reg  clk      = 1'b0;
reg  SYS_NRST = 1'b0;
reg  uart_rxd = 1'b1;
wire uart_txd;

always #5 clk = ~clk;

system_top dut (
    .clk     (clk),
    .SYS_NRST(SYS_NRST),
    .uart_rxd(uart_rxd),
    .uart_txd(uart_txd)
);

// UART 8O2: старт, 8 бит данных, нечётная чётность, 2 стоп-бита.
task automatic send_byte(input [7:0] data, input integer bit_time);
    uart_rxd = 1'b0;
    #bit_time;

    for (int i = 0; i < 8; i = i + 1) begin
        uart_rxd = data[i];
        #bit_time;
    end

    uart_rxd = ~^data;
    #bit_time;
    uart_rxd = 1'b1;
    #(2*bit_time);
endtask

task automatic expect_byte(input [7:0] expected, input integer bit_time);
    reg [7:0] data;

    @(negedge uart_txd);
    #(bit_time + bit_time/2);

    for (int i = 0; i < 8; i = i + 1) begin
        data[i] = uart_txd;
        #bit_time;
    end

    if (data !== expected || uart_txd !== (~^data))
        $fatal(1, "UART: expected %h, received %h or bad parity", expected, data);

    #bit_time;
    if (uart_txd !== 1'b1)
        $fatal(1, "UART: bad first stop bit");

    #bit_time;
    if (uart_txd !== 1'b1)
        $fatal(1, "UART: bad second stop bit");
endtask

task automatic exchange(input string request, input string response,
                        input integer bit_time);
    fork
        begin
            for (int i = 0; i < request.len(); i = i + 1)
                send_byte(request[i], bit_time);
            send_byte(8'h0D, bit_time);
            send_byte(8'h0A, bit_time);
        end
        begin
            for (int i = 0; i < response.len(); i = i + 1)
                expect_byte(response[i], bit_time);
            expect_byte(8'h0D, bit_time);
            expect_byte(8'h0A, bit_time);
        end
    join

    // Дожидаемся конца последнего стоп-бита ответа.
    #bit_time;
endtask

initial begin
    repeat (5) @(negedge clk);
    SYS_NRST = 1'b1;
    repeat (10) @(negedge clk);

    // 6 / 2 = 3, без исключений.
    exchange("CALC 4018000000000000 4000000000000000",
             "OK 4008000000000000 00", BIT_19200);

    exchange("PROG BEGIN",              "PROG OK", BIT_19200);
    exchange("PROG WRITE 3FF 300003FF", "PROG OK", BIT_19200);
    if (dut.cpu.PROG.BRAM[1023] !== 32'h3000_03FF)
        $fatal(1, "PROG: word was not written");
    exchange("PROG RUN",                "PROG OK", BIT_19200);

    // Подтверждение приходит ещё на 19200 бод.
    exchange("UART SET 115200 O 2", "UART OK", BIT_19200);

    // 1 / 0 = +Inf, установлен флаг DZ.
    exchange("CALC 3FF0000000000000 0000000000000000",
             "OK 7FF0000000000000 08", BIT_115200);

    $display("PASS: CALC, PROG, UART SET");
    $finish;
end

initial #150_000_000 $fatal(1, "System test timeout");

endmodule