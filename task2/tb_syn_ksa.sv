// Testbench to test ksa synthesis (same as ksa rtl)

`timescale 1ps / 1ps

module tb_syn_ksa();

    // error signal
    logic err;

    // DUT signals
    logic        clk;
    logic        rst_n;
    logic        en;
    logic        rdy;
    logic [23:0] key;
    logic [7:0]  addr;
    logic [7:0]  rddata;
    logic [7:0]  wrdata;
    logic        wren;

    // instantiate DUT
    ksa DUT (
        .clk    (clk),
        .rst_n  (rst_n),
        .en     (en),
        .rdy    (rdy),
        .key    (key),
        .addr   (addr),
        .rddata (rddata),
        .wrdata (wrdata),
        .wren   (wren)
    );

    // clock
    initial begin
        clk = 1'b0;
        forever #10 clk = !clk;
    end

    // set key
    assign key = 24'h00033c;

    // s_mem init signals
    logic       init;
    logic [7:0] init_addr;
    logic [7:0] init_wrdata;
    logic       init_wren;

    // s_mem model
    logic [7:0] s_mem [256];
    always_ff @(posedge clk) begin
        if (init) begin
            if (init_wren) s_mem[init_addr] <= init_wrdata;
            rddata <= s_mem[init_addr];
        end else begin
            if (wren) s_mem[addr] <= wrdata;
            rddata <= s_mem[addr];
        end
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
        err   = 1'b0;
        rst_n = 1'b1;
        en    = 1'b0;
        $display("[%0t] Testing ksa", $time);
        @(posedge clk);

        // initialise s_mem by running init
        $display("[%0t] Initialising s_mem", $time);
        init = 1'b1;
        for (int i = 0; i < 256; i++) begin
            init_wrdata = i;
            init_addr   = i;
            init_wren   = 1'b1;
            @(posedge clk);
        end
        init = 1'b0;

        // hold reset for 5 cycles
        rst_n = 1'b0;
        $display("[%0t] Resetting", $time);
        repeat (5) @(posedge clk);
        rst_n = 1'b1;

        // wait until rdy asserted
        wait (rdy == 1'b1);
        $display("[%0t] DUT ready after reset", $time);

        // check if rdy holds after 5 cycles
        repeat (5) @(posedge clk);
        if (rdy != 1'b1) begin
            err = 1'b1;
            $display("[%0t] Error: rdy does not hold 5 cycles after reset.", $time);
            $stop;
        end

        // start ksa (hold en for one cycle)
        en = 1'b1;
        $display("[%0t] Starting ksa (asserted en)", $time);
        @(posedge clk);
        en = 1'b0;

        // wait for one cycle, then wait until ksa completes
        @(posedge clk);
        $display("ksa running...");
        wait (rdy == 1'b1);

        // verify memory contents
        $display("[%0t] ksa writes complete, verifying memory", $time);
        for (int i = 0; i < 256; i = i + 1) begin
            if (s_mem[i] != expected_s_mem[i]) begin
                err = 1'b1;
                $display("[%0t] Error: s_mem content wrong.", $time);
                $display("s_mem[%0d] = %0h, expected = %0h", i, s_mem[i], expected_s_mem[i]);
                $stop;
            end
            @(posedge clk);
        end

        $display("[%0t] Memory verification complete", $time);

        // --------------------------------------------------------------------------------------------

        // check wren == 0
        if (wren != 1'b0) begin
            err = 1'b1;
            $display("[%0t] Error: wren is not deasserted after ksa is complete.", $time);
            $stop;
        end

        // check rdy == 1
        if (rdy != 1'b1) begin
            err = 1'b1;
            $display("[%0t] Error: rdy is not asserted after ksa is complete.", $time);
            $stop;
        end

        // check if wren and rdy maintain their values after 5 cycles
        repeat (5) @(posedge clk);
        if (wren != 1'b0) begin
            err = 1'b1;
            $display("[%0t] Error: wren is not deasserted 5 cycles after ksa is complete.", $time);
            $stop;
        end
        if (rdy != 1'b1) begin
            err = 1'b1;
            $display("[%0t] Error: rdy is not asserted 5 cycles after ksa is complete.", $time);
            $stop;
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

endmodule: tb_syn_ksa
