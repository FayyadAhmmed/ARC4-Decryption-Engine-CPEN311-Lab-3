`timescale 1ps / 1ps

module tb_syn_task2();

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
    task2 dut (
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

    // initialisation variables
    logic [23:0] key;
    logic [7:0] j;
    int imod3;
    logic [7:0] tmp;
    logic [7:0] key_byte;

    // expected RAM at the end of test with key 00033c
    logic [7:0] expected [256];
    initial begin
        key = 24'h311;
        for (int i = 0; i < 256; i = i + 1) begin
            expected[i] = i;
        end
        j = 8'd0;
        for (int i = 0; i < 256; i = i + 1) begin
            imod3 = i % 3;
            case (imod3)
                2'd2: key_byte = key[7:0];
                2'd1: key_byte = key[15:8];
                2'd0: key_byte = key[23:16];
                default: key_byte = 8'd0;
            endcase
            j = (j + expected[i] + key_byte) & 8'hFF;
            tmp = expected[i];
            expected[i] = expected[j];
            expected[j] = tmp;
        end
    end

    // test
    initial begin
        // set key
        SW = 10'h311;

        // reset
        KEY[3] = 1'b0;
        $display("[%0t] Testing KSA", $time);
        repeat (5) @(posedge clk);
        KEY[3] = 1'b1;

        // wait until ksa is complete
        wait (LEDR[0] == 1'b1);
        repeat (5) @(posedge clk);
        $display("[%0t] Done testing KSA. Checking memory contents.", $time);

        for (int i = 0; i < 256; i++) begin
            assert (dut.\s|altsyncram_component|auto_generated|altsyncram1|ram_block3a0 .ram_core0.ram_core0.mem[i] == expected[i])
            else $fatal("[%0t] Memory content incorrect. addr=%0d, data=%d, expected=%0d",
                $time, i, dut.\s|altsyncram_component|auto_generated|altsyncram1|ram_block3a0 .ram_core0.ram_core0.mem[i], expected[i]);
        end

        $display("[%0t] TEST PASSED", $time);
        $stop;
    end

endmodule: tb_syn_task2
