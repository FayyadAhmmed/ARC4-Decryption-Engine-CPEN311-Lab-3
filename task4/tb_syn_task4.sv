`timescale 1ps / 1ps

module tb_syn_task4();

// Your testbench goes here.

    logic CLOCK_50;
    logic [3:0] KEY;
    logic [9:0] SW;
        logic [6:0] HEX0, HEX1, HEX2, HEX3, HEX4, HEX5;
        logic [9:0] LEDR;

    task4 dut(
        .CLOCK_50(CLOCK_50),
        .KEY(KEY),
        .SW(SW),
        .HEX0(HEX0),
        .HEX1(HEX1),
        .HEX2(HEX2),
        .HEX3(HEX3),
        .HEX4(HEX4),
        .HEX5(HEX5),
        .LEDR(LEDR)
    );

    //clock
    initial begin
        CLOCK_50 = 1'b0;
        forever #10 CLOCK_50 = !CLOCK_50;
    end

    //test
    initial begin
        $readmemh("test3.memh",dut.\ct|altsyncram_component|auto_generated|altsyncram1|ram_block3a0 .ram_core0.ram_core0.mem);
        //reset
        KEY[3] = 1'b0;
        @(posedge CLOCK_50);
        KEY[3] = 1'b1;
        repeat (100) @(posedge CLOCK_50);

        wait(LEDR[0] == 1'b1);
        //since we cannot check internal signals in syn tb, we check our 7seg display if it is ouputting dashes or numbers. If outputting dash, it means that we don't have the key so it failed.
        if(HEX0 == 7'b011_1111) begin
            $display("TEST 1 FAILED");
        end else begin
            $display("TEST 1 PASSED, Key is ");
            $display("%h%h%h%h%h%h", HEX5,HEX4,HEX3,HEX2,HEX1,HEX0);
        end

        //TEST 2
        $readmemh("test4.memh",dut.\ct|altsyncram_component|auto_generated|altsyncram1|ram_block3a0 .ram_core0.ram_core0.mem);
        KEY[3] = 1'b0;
        @(posedge CLOCK_50);
        KEY[3] = 1'b1;
        repeat (100) @(posedge CLOCK_50);

        wait(LEDR[0] == 1'b1);
        //since we cannot check internal signals in syn tb, we check our 7seg display if it is ouputting dashes or numbers. If outputting dash, it means that we don't have the key so it failed
        if(HEX0 == 7'b011_1111) begin
            $display("TEST 2 FAILED");
        end else begin
            $display("TEST 2 PASSED, Key is ");
            $display("%h%h%h%h%h%h", HEX5,HEX4,HEX3,HEX2,HEX1,HEX0);
        end

        $stop;
    end
endmodule: tb_syn_task4
