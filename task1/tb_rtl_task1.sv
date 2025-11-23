`timescale 1ps / 1ps

module tb_rtl_task1();

    // dut signals
    logic clk;
    logic [3:0] KEY;
    logic [9:0] SW;
    logic [6:0] HEX0;
    logic [6:0] HEX1;
    logic [6:0] HEX2;
    logic [6:0] HEX3;
    logic [6:0] HEX4;
    logic [6:0] HEX5;
    logic [9:0] LEDR;

    // instantiate dut
    task1 dut (
        .CLOCK_50 (clk),
        .KEY      (KEY),
        .SW       (SW),
        .HEX0     (HEX0),
        .HEX1     (HEX1),
        .HEX2     (HEX2),
        .HEX3     (HEX3),
        .HEX4     (HEX4),
        .HEX5     (HEX5),
        .LEDR     (LEDR)
        );

    // clock
    initial begin
        clk = 1'b0;
        forever #10 clk = !clk;
    end

    // test
    initial begin
        // reset
        KEY[3] = 1'b0;
        $display("[%0t] Resetting", $time);
        repeat (5) @(posedge clk);
        KEY[3] = 1'b1;

        // wait for initialisation to finish
        repeat (5) @(posedge clk);

        // wait until rdy asserted
        wait (dut.rdy == 1'b1);
        repeat (5) @(posedge clk);
        $display("[%0t] Resetting done. Checking memory contents.", $time);

        for (int i = 0; i < 256; i++) begin
            assert (dut.s.altsyncram_component.m_default.altsyncram_inst.mem_data[i] == i)
            else $fatal("[%0t] Memory content incorrect. addr=%0d, data=%d, expected=%0d",
                $time, i, dut.s.altsyncram_component.m_default.altsyncram_inst.mem_data[i], i);
        end

        $display("[%0t] TEST PASSED", $time);

        // visually inspect reset behaviour on waveform
        KEY[3] = 1'b0;
        repeat (5) @(posedge clk);
        KEY[3] = 1'b1;
        repeat (5) @(posedge clk);

        $stop;
    end


endmodule: tb_rtl_task1
