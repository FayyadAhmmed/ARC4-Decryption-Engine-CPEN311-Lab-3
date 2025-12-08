// Testbench to test task3 synthesis

`timescale 1ps / 1ps

module tb_syn_task3();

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

    // instantiate DUT
    task3 DUT (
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

    // set test key
    logic [23:0] key;
    assign key = 24'h000018;

    // test cyphertext
    logic [7:0] ct [256];

    // expected_pt calculation variables
    logic [7:0] temporary_s_mem [256];
    logic [7:0] expected_pt_mem [256];
    logic [7:0] j;        // ksa
    int         imod3;    // ksa
    logic [7:0] key_byte; // ksa
    logic [7:0] tmp;      // ksa
    logic [7:0] prga_i, prga_j, length;  // prga

    // test
    initial begin
        // read test cyphertext
        $readmemh("test2.memh", ct);

        // load cyphertext
        #10; // delay to avoid interfering with altsyncram initial block
        for (int i = 0; i < 256; i = i + 1) begin
            DUT.\ct|altsyncram_component|auto_generated|altsyncram1|ram_block3a0 .ram_core0.ram_core0.mem[i] = ct[i];
        end

        // begin test
        err = 1'b0;
        KEY = 4'b1111;
        SW  = 10'b0000000000;
        $display("[%0t] Testing task3", $time);
        @(posedge clk);

        // set key
        SW = 10'h018;

        // --------------------------------------------------------------------------------------------
        // calculate expected_pt after running prga

        // run init
        for (int i = 0; i < 256; i = i + 1) begin
            temporary_s_mem[i] = i;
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
            j = (j + temporary_s_mem[i] + key_byte) & 8'hFF;
            tmp = temporary_s_mem[i];
            temporary_s_mem[i] = temporary_s_mem[j];
            temporary_s_mem[j] = tmp;
        end

        // run prga
        prga_i = 8'd0;
        prga_j = 8'd0;
        length = ct[0];
        for (int k = 1; k <= length; k = k + 1) begin
            prga_i = (prga_i + 8'd1) & 8'hFF;
            prga_j = (prga_j + temporary_s_mem[prga_i]) & 8'hFF;
            tmp = temporary_s_mem[prga_i];
            temporary_s_mem[prga_i] = temporary_s_mem[prga_j];
            temporary_s_mem[prga_j] = tmp;
            expected_pt_mem[k] = temporary_s_mem[(temporary_s_mem[prga_i] + temporary_s_mem[prga_j]) & 8'hFF] ^ ct[k];
        end
        expected_pt_mem[0] = length;
        // --------------------------------------------------------------------------------------------

        // hold reset for 5 cycles
        KEY[3] = 1'b0;
        $display("[%0t] Resetting", $time);
        repeat (5) @(posedge clk);
        KEY[3] = 1'b1;

        // wait until rdy asserted
        wait (LEDR[0] == 1'b1);
        $display("[%0t] Resetting done. Checking memory contents.", $time);

        // check memory contents
        for (int i = 0; i < length; i++) begin
            if (DUT.\pt|altsyncram_component|auto_generated|altsyncram1|ram_block3a0 .ram_core0.ram_core0.mem[i] != expected_pt_mem[i]) begin
                err = 1'b1;
                $display("[%0t] Error: Memory content incorrect. addr = %0d, data = %0d, expected = %0d",
                    $time, i, DUT.\pt|altsyncram_component|auto_generated|altsyncram1|ram_block3a0 .ram_core0.ram_core0.mem[i], expected_pt_mem[i]);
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

endmodule: tb_syn_task3
