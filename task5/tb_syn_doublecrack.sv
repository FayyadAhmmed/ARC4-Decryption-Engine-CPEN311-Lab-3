// Testbench to test doublecrack rtl

`timescale 1ps / 1ps

module tb_syn_doublecrack();

    // error signal
    logic err;

    // DUT signals
    logic        clk;
    logic        rst_n;
    logic        en;
    logic        rdy;
    logic [23:0] key;
    logic        key_valid;

    logic [7:0]  ct_addr;
    logic [7:0]  ct_rddata;

    // instantiate DUT
    doublecrack DUT (
        .clk       (clk),
        .rst_n     (rst_n),
        .en        (en),
        .rdy       (rdy),
        .key       (key),
        .key_valid (key_valid),
        .ct_addr   (ct_addr),
        .ct_rddata (ct_rddata)
    );

    // clock
    initial begin
        clk = 1'b0;
        forever #10 clk = !clk;
    end

    // ct_mem model
    logic [7:0] ct_mem [256];
    always_ff @(posedge clk) begin
        ct_rddata <= ct_mem[ct_addr];
    end

    // test cyphertexts
    logic [7:0] ct1 [256];
    logic [7:0] ct2 [256];

    // test variables
    logic [7:0] length;

    // test
    initial begin
        // read test cyphertexts
        $readmemh("test3.memh", ct1);
        $readmemh("test4.memh", ct2);

        // begin test
        err   = 1'b0;
        rst_n = 1'b1;
        en    = 1'b0;
        $display("[%0t] Testing doublecrack", $time);
        @(posedge clk);

        // test3 then test4
        for (int test = 1; test <= 2; test++) begin
            $display("\n[%0t] Testing doublecrack, test #%0d:", $time, test);

            // select cyphertext
            case (test)
                1: ct_mem = ct1;
                2: ct_mem = ct2;
                default: ;
            endcase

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

            // start crack (hold en for one cycle)
            en = 1'b1;
            $display("[%0t] Starting doublecrack (asserted en)", $time);
            @(posedge clk);
            en = 1'b0;

            // wait for one cycle, then wait until crack completes
            @(posedge clk);
            $display("doublecrack running...");
            wait (rdy == 1'b1);

            // crack complete
            $display("[%0t] doublecrack complete", $time);

            // check whether key is valid
            case (key_valid)
                0: begin
                    err = 1'b1;
                    $display("[%0t] Error: key not found.", $time);
                    $stop;
                end

                1: $display("[%0t] Key found: %06h", $time, key);

                default: ;
            endcase

            length = ct_mem[0];

            // verify whether pt_mem contents are valid ASCII (0x20...0x7E)
            $display("[%0t] Verifying pt_mem contents", $time);
            for (int i = 1; i <= length; i++) begin
                if (!(DUT.\pt|altsyncram_component|auto_generated|altsyncram1|ram_block3a0 .ram_core0.ram_core0.mem[i] >= 8'h20 && DUT.\pt|altsyncram_component|auto_generated|altsyncram1|ram_block3a0 .ram_core0.ram_core0.mem[i] >= 8'h20 && DUT.\pt|altsyncram_component|auto_generated|altsyncram1|ram_block3a0 .ram_core0.ram_core0.mem[i] >= 8'h20 && DUT.\pt|altsyncram_component|auto_generated|altsyncram1|ram_block3a0 .ram_core0.ram_core0.mem[i] <= 8'h7e)) begin
                    err = 1'b1;
                    $display("[%0t] Error: pt_mem content not valid ASCII.", $time);
                    $display("pt_mem[%0d] = %0h (expected 20...7E).", i, DUT.\pt|altsyncram_component|auto_generated|altsyncram1|ram_block3a0 .ram_core0.ram_core0.mem[i] >= 8'h20 && DUT.\pt|altsyncram_component|auto_generated|altsyncram1|ram_block3a0 .ram_core0.ram_core0.mem[i]);
                end
            end

            $display("[%0t] Memory verification complete", $time);

            // wait before next test
            repeat (10) @(posedge clk);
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

endmodule: tb_syn_doublecrack
