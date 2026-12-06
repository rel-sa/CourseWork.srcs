`timescale 1ns / 1ps

module system_top_tb;

localparam      CLK_PERIOD     = 8;               // 125 МГц
localparam real FPU_CLK_PERIOD = 1000.0 / 150.0;  // 150 МГц

localparam FIFO_SIZE = 8;
localparam REQUESTS  = 2*FIFO_SIZE + 2;

// Ускоренный UART для моделирования: делители 24 и 4.
localparam BIT_19200  = 8*24*CLK_PERIOD;
localparam BIT_115200 = 8* 4*CLK_PERIOD;

reg  clk      = 1'b0;
reg  fpu_clk  = 1'b0;
reg  SYS_NRST = 1'b0;
reg  uart_rxd = 1'b1;
wire uart_txd;

integer responses;
integer prog_replies;
string  line;
string  expected;

always #(CLK_PERIOD/2)
    clk = ~clk;

always #(FPU_CLK_PERIOD/2.0)
    fpu_clk = ~fpu_clk;

system_top #(
    .FIFO_SIZE(FIFO_SIZE)
) dut (
    .clk     (clk),
    .fpu_clk (fpu_clk),
    .SYS_NRST(SYS_NRST),
    .uart_rxd(uart_rxd),
    .uart_txd(uart_txd)
);

defparam dut.uart_buffered.DEFAULT_DIV = 16'd24;
defparam dut.uart_cfg_rx.CLK_HZ = 3_686_400;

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

task automatic send_line(input string text, input integer bit_time);
    for (int i = 0; i < text.len(); i = i + 1)
        send_byte(text[i], bit_time);
    send_byte(8'h0D, bit_time);
    send_byte(8'h0A, bit_time);
endtask

task automatic receive_byte(output reg [7:0] data, input integer bit_time);
    @(negedge uart_txd);
    #(bit_time + bit_time/2);

    for (int i = 0; i < 8; i = i + 1) begin
        data[i] = uart_txd;
        #bit_time;
    end

    if (uart_txd !== (~^data))
        $fatal(1, "UART: bad parity for %h", data);

    #bit_time;
    if (uart_txd !== 1'b1)
        $fatal(1, "UART: bad first stop bit");

    #bit_time;
    if (uart_txd !== 1'b1)
        $fatal(1, "UART: bad second stop bit");
endtask

task automatic receive_line(output string text, input integer bit_time);
    reg [7:0] data;

    text = "";
    receive_byte(data, bit_time);
    while (data != 8'h0D) begin
        text = {text, data};
        receive_byte(data, bit_time);
    end

    receive_byte(data, bit_time);
    if (data !== 8'h0A)
        $fatal(1, "UART: expected LF after CR");
endtask

task automatic exchange(input string request, input string response,
                        input integer bit_time);
    string received;

    fork
        send_line(request, bit_time);
        receive_line(received, bit_time);
    join

    if (received != response)
        $fatal(1, "Expected '%s', received '%s'", response, received);

    #(2*bit_time);
endtask

always @(posedge clk)
    if (!dut.rst && dut.programming &&
        ((dut.prog_loader.calc_pending !== 0) ||
         (dut.fpu_pending !== 0)))
        $fatal(1, "PROG BEGIN: unfinished operations remain");

initial begin
    repeat (5) @(negedge clk);
    SYS_NRST = 1'b1;
    repeat (10) @(negedge clk);

    exchange("CALC 4018000000000000 4000000000000000",
             "OK 4008000000000000 00", BIT_19200);

    // Задерживаем запуск ядра и передачу ответов, чтобы заполнить FIFO.
    @(negedge clk);
    force dut.fpu_busy    = 1'b1;
    force dut.calc_tx_full = 1'b1;

    // Точные операции (2*i)/2 = i дают различимые ответы.
    for (int i = 1; i <= REQUESTS; i = i + 1)
        send_line($sformatf("CALC %016h 4000000000000000",
                           $realtobits(2.0*i)), BIT_19200);

    repeat (100) @(negedge clk);

    if (dut.req_full !== 1'b1 || dut.fpu_req_full !== 1'b1)
        $fatal(1, "Input FIFOs did not fill while FPU was busy");

    // Одна операция в мосте, две полные FIFO и один запрос в cmd_rx.
    if (dut.prog_loader.calc_pending !== REQUESTS - 1 ||
        dut.cmd_valid !== 1'b1)
        $fatal(1, "Wrong accepted request count while input was blocked");

    release dut.fpu_busy;

    // После заполнения обеих выходных FIFO мост удерживает ещё один результат.
    wait (dut.resp_full && dut.fpu_resp_full && dut.bridge_resp_valid);

    send_line("PROG BEGIN", BIT_19200);
    repeat (100) @(negedge clk);

    if (dut.prog_cmd_valid !== 1'b1 ||
        dut.prog_cmd_op !== 2'd0 ||
        dut.programming !== 1'b0 ||
        dut.prog_loader.calc_pending == 0)
        $fatal(1, "PROG BEGIN did not wait for outstanding results");

    responses  = 0;
    prog_replies = 0;

    // PROG OK может попасть между целыми строками ответов CALC.
    fork
        begin
            @(negedge clk);
            release dut.calc_tx_full;
        end
        begin
            repeat (REQUESTS + 1) begin
                receive_line(line, BIT_19200);
                if (line == "PROG OK") begin
                    prog_replies = prog_replies + 1;
                end else begin
                    expected = $sformatf("OK %016h 00",
                                         $realtobits(1.0*(responses + 1)));
                    expected = expected.toupper();
                    if (line != expected)
                        $fatal(1, "CALC order/data: expected '%s', got '%s'",
                               expected, line);
                    responses = responses + 1;
                end
            end
        end
    join
    #(2*BIT_19200);

    if (responses != REQUESTS || prog_replies != 1 ||
        dut.prog_loader.calc_pending !== 0 ||
        dut.programming !== 1'b1)
        $fatal(1, "Wrong final state after queued CALC and PROG BEGIN");

    exchange("PROG WRITE 3FF 300003FF", "PROG OK", BIT_19200);
    if (dut.cpu.PROG.BRAM[1023] !== 32'h3000_03FF)
        $fatal(1, "PROG: word was not written");
    exchange("PROG RUN", "PROG OK", BIT_19200);

    exchange("CALC 3FF0000000000000 0000000000000000",
             "OK 7FF0000000000000 08", BIT_19200);

    exchange("UART SET 115200 O 2", "UART OK", BIT_19200);
    if (dut.uart_buffered.uart_div !== 16'd4)
        $fatal(1, "UART SET did not apply the new divider");

    exchange("CALC 3FF0000000000000 4008000000000000",
             "OK 3FD5555555555555 01", BIT_115200);

    @(negedge clk);
    SYS_NRST = 1'b0;
    repeat (5) @(negedge clk);
    SYS_NRST = 1'b1;
    repeat (10) @(negedge clk);

    if (dut.cpu.PROG.BRAM[1023] !== 32'h3000_03FF ||
        dut.uart_buffered.uart_div !== 16'd24)
        $fatal(1, "Wrong PROG memory or UART settings after reset");

    exchange("CALC 4018000000000000 4000000000000000",
             "OK 4008000000000000 00", BIT_19200);

    $display("PASS: FIFO backpressure/order, PROG drain/restart, UART SET, reset");
    $finish;
end

initial #150_000_000 $fatal(1, "System test timeout");

endmodule

