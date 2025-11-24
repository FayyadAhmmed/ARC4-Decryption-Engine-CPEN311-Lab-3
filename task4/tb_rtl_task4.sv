`timescale 1ps / 1ps

module tb_rtl_task4();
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
        $readmemh("test3.memh",dut.ct.altsyncram_component.m_default.altsyncram_inst.mem_data);

        //reset
        KEY[3] = 1'b0;
        @(posedge CLOCK_50);
        KEY[3] = 1'b1;
        repeat (100) @(posedge CLOCK_50);

        wait(dut.c.rdy == 1);
        repeat (100) @(posedge CLOCK_50);
        //checking if our key is valid, if == 1 then we have a valid key
        if (dut.c.key_valid == 1'b1) begin
            $display("TEST 1 PASSED: Key=%h", dut.c.key);
            $display("%h%h%h%h%h%h", HEX5,HEX4,HEX3,HEX2,HEX1,HEX0);
        end else begin
            $display("TEST 1 FAILED: No key found");
            $display("%h%h%h%h%h%h", HEX5,HEX4,HEX3,HEX2,HEX1,HEX0);
        end

        //TEST 2
        $readmemh("test4.memh",dut.ct.altsyncram_component.m_default.altsyncram_inst.mem_data);
        KEY[3] = 1'b0;
        @(posedge CLOCK_50);
        KEY[3] = 1'b1;
        repeat (100) @(posedge CLOCK_50);

        wait(dut.c.rdy == 1);
        repeat (100) @(posedge CLOCK_50);
        //checking if our key is valid, if == 1 then we have a valid key
        if (dut.c.key_valid == 1'b1) begin
            $display("TEST 2 PASSED: Key=%h", dut.c.key);
            $display("%h%h%h%h%h%h", HEX5,HEX4,HEX3,HEX2,HEX1,HEX0);
        end else begin
            $display("TEST 2 FAILED: No key found");
            $display("%h%h%h%h%h%h", HEX5,HEX4,HEX3,HEX2,HEX1,HEX0);
        end

        $stop;
    end
endmodule: tb_rtl_task4
