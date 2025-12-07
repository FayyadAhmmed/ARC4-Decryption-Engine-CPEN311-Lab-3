// Testbench to test task2 rtl

`timescale 1ps / 1ps

module tb_syn_task2();

    // error signal
    logic err;

    // DUT signals
    logic       clk;
    logic [3:0] KEY;
    logic [9:0] SW;
    logic [6:0] HEX0;
    logic [6:0] HEX1;
    logic [6:0] HEX2;
    logic [6:0] HEX3;
    logic [6:0] HEX4;
    logic [6:0] HEX5;
    logic [9:0] LEDR;

    // key
    logic [23:0] key;

    // instantiate DUT
    task2 DUT (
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

    // --------------------------------------------------------------------------------------------
    // calculate expected s_mem after running ksa
    logic [7:0] expected_s_mem [256];

    // required variables
    logic [7:0] j;
    int         imod3;
    logic [7:0] key_byte;
    logic [7:0] tmp;

    initial begin
        // set key
        key = 24'h311;

        // run init
        for (int i = 0; i < 256; i = i + 1) begin
            expected_s_mem[i] = i;
        end

        // run ksa
        j = 8'd0;
        for (int i = 0; i < 256; i = i + 1) begin
            imod3 = i % 3;
            case (imod3)
                2'd2: key_byte = key[7:0];
                2'd1: key_byte = key[15:8];
                2'd0: key_byte = key[23:16];
                default: key_byte = 8'd0;
            endcase
            j = (j + expected_s_mem[i] + key_byte) & 8'hFF;
            tmp = expected_s_mem[i];
            expected_s_mem[i] = expected_s_mem[j];
            expected_s_mem[j] = tmp;
        end
    end
    // --------------------------------------------------------------------------------------------

    // test
    initial begin
        // begin test
        err = 1'b0;
        KEY = 4'b1111;
        SW  = 10'b0000000000;
        $display("[%0t] Testing task2", $time);
        @(posedge clk);

        // set key
        SW = 10'h311;

        // hold reset for 5 cycles
        KEY[3] = 1'b0;
        $display("[%0t] Resetting", $time);
        repeat (5) @(posedge clk);
        KEY[3] = 1'b1;

        // wait until rdy asserted
        wait (LEDR[0] == 1'b1);
        $display("[%0t] Resetting done. Checking memory contents.", $time);

        // check memory contents
        for (int i = 0; i < 256; i++) begin
            if (DUT.\s|altsyncram_component|auto_generated|altsyncram1|ram_block3a0 .ram_core0.ram_core0.mem[i] != expected_s_mem[i]) begin
                err = 1'b1;
                $display("[%0t] Error: Memory content incorrect. addr = %0d, data = %0d, expected = %0d",
                    $time, i, DUT.\s|altsyncram_component|auto_generated|altsyncram1|ram_block3a0 .ram_core0.ram_core0.mem[i], expected_s_mem[i]);
                $stop;
            end
        end

        // tests complete
        if (err != 1'b0) begin
            $display("\n[%0t] Test complete. There were failing tests.", $time);
            $stop;
        end else begin
            $display("\n[%0t] Test complete. All tests passed.", $time);
            $stop;
        end
    end

endmodule: tb_syn_task2
