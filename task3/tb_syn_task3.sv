`timescale 1ps / 1ps

module tb_syn_task3();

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

    // ciphertext array
    logic [7:0] ct [256];

    // expected plaintext calculation arrays and variables
    logic [7:0] s [256];
    logic [7:0] pt [256];
    logic [7:0] j;
    int imod3;
    logic [7:0] tmp;
    logic [7:0] key_byte;
    logic [7:0] length;
    logic [7:0] i_pt, j_pt;

    // instantiate dut
    task3 dut (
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
        #10; // delay to avoid interferance with altsyncram initial block
        // set ciphertext memory
        $readmemh("test2.memh", ct);
        #10;
        for (int i = 0; i < 256; i = i + 1) begin
        	dut.\ct|altsyncram_component|auto_generated|altsyncram1|ram_block3a0 .ram_core0.ram_core0.mem[i] = ct[i];
        end
        #10;

        // set key
        SW = 10'h18;

        // reset
        KEY[3] = 1'b0;
        $display("[%0t] Testing ARC4", $time);
        repeat (5) @(posedge clk);
        //-----------------------------------------------------------------------------------
        // run init
        for (int i = 0; i < 256; i = i + 1) begin
            s[i] = i;
        end

        // run ksa
        j = 8'd0;
        for (int i = 0; i < 256; i = i + 1) begin
            imod3 = i % 3;
            case (imod3)
                2'd2: key_byte = 8'h18;
                2'd1: key_byte = 8'h0;
                2'd0: key_byte = 8'h0;
                default: key_byte = 8'd0;
            endcase
            j = (j + s[i] + key_byte) & 8'hFF;
            tmp = s[i];
            s[i] = s[j];
            s[j] = tmp;
        end

        // compute plaintext
        i_pt = 8'd0;
        j_pt = 8'd0;
        length = ct[0];
        pt[0] = length;
        for (int k = 1; k <= length; k = k + 1) begin
            i_pt = (i_pt + 1) & 8'hFF;
            j_pt = (j_pt + s[i_pt]) & 8'hFF;
            tmp = s[i_pt];
            s[i_pt] = s[j_pt];
            s[j_pt] = tmp;
            pt[k] = s[(s[i_pt] + s[j_pt]) & 8'hFF] ^ ct[k];
        end
        //-----------------------------------------------------------------------------------
        KEY[3] = 1'b1;

        // wait until arc4 is complete
        wait (LEDR[0] == 1'b1);
        repeat (5) @(posedge clk);
        $display("[%0t] Done testing ARC4. Checking plaintext memory contents.", $time);

        for (int i = 0; i <= length; i++) begin
            assert (dut.\pt|altsyncram_component|auto_generated|altsyncram1|ram_block3a0 .ram_core0.ram_core0.mem[i] == pt[i])
            else $fatal("[%0t] Memory content incorrect. addr=%0d, data=%d, expected=%0d",
                $time, i, dut.\pt|altsyncram_component|auto_generated|altsyncram1|ram_block3a0 .ram_core0.ram_core0.mem[i], pt[i]);
        end

        $display("[%0t] TEST PASSED", $time);
        $stop;
    end

endmodule: tb_syn_task3
