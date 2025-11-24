`timescale 1ps / 1ps

module tb_rtl_arc4();

    // DUT signals
    logic clk;
    logic rst_n;
    logic en;
    logic rdy;
    logic [23:0] key;

    logic [7:0] ct_addr;
    logic [7:0] ct_rddata;

    logic [7:0] pt_addr;
    logic [7:0] pt_rddata;
    logic [7:0] pt_wrdata;
    logic pt_wren;

    // instantiate DUT
    arc4 DUT (
        .clk      (clk),
        .rst_n    (rst_n),
        .en       (en),
        .rdy      (rdy),
        .key      (key),

        .ct_addr  (ct_addr),
        .ct_rddata(ct_rddata),

        .pt_addr  (pt_addr),
        .pt_rddata(pt_rddata),
        .pt_wrdata(pt_wrdata),
        .pt_wren  (pt_wren)
    );

    // clock
    initial begin
        clk = 1'b0;
        forever #10 clk = !clk;
    end

    // RAM initialisation variables
    logic [7:0] j;
    int imod3;
    logic [7:0] tmp;
    logic [7:0] key_byte;
    logic RAM_init;
    logic [7:0] wrdata_init;
    logic [7:0] addr_init;
    logic wren_init;
    // select which memory to init: 0 = ct_mem, 1 = pt_mem
    logic [1:0] init_sel;

    // test variables
    logic [7:0] s_local [256];
    logic [7:0] i_reg, j_reg, k_reg, length;
    logic [7:0] pad_index;
    logic [7:0] pad;
    logic [7:0] length_local;
    int write_len;
    int ct_select;

    // RAMs
    logic [7:0] ct_mem [256];
    logic [7:0] pt_mem [256];

    // expected plaintext memory
    logic [7:0] expected_pt1 [256];
    logic [7:0] expected_pt2 [256];

    // expected plaintext memory calculation variables
    logic [7:0] s_tmp1 [256];
    logic [7:0] s_tmp2 [256];
    logic [23:0] key1;
    logic [23:0] key2;
    logic [7:0] i_local1;
    logic [7:0] j_local2;
    logic [7:0] i_local2;
    int i;
    int k;
    int len1;
    int len2;

    // ciphertext arrays
    logic [7:0] ct1 [256];
    logic [7:0] ct2 [256];

    // RAM model
    always_ff @(posedge clk) begin
        // initialisation
        if (RAM_init) begin
            if (wren_init) begin
                case (init_sel)
                    2'd0: ct_mem[addr_init] <= wrdata_init;
                    2'd1: pt_mem[addr_init] <= wrdata_init;
                    default: ;
                endcase
            end
            ct_rddata <= ct_mem[addr_init];
            pt_rddata <= pt_mem[addr_init];
        end else begin
            // DUT writes
            if (pt_wren) pt_mem[pt_addr] <= pt_wrdata;

            // DUT reads
            ct_rddata <= ct_mem[ct_addr];
            pt_rddata <= pt_mem[pt_addr];
        end
    end

    // fill ciphertext arrays and calculate plaintext
    initial begin
        $readmemh("test1.memh", ct1);
        $readmemh("test2.memh", ct2);

        // key1
        key1 = 24'h1E4600;
        // KSA for key1
        for (i = 0; i < 256; i = i + 1) begin
            s_tmp1[i] = i[7:0];
        end
        j = 8'd0;
        for (i = 0; i < 256; i = i + 1) begin
            imod3 = i % 3;
            case (imod3)
                0: tmp = key1[23:16];
                1: tmp = key1[15:8];
                2: tmp = key1[7:0];
                default: tmp = 8'h00;
            endcase
            j = (j + s_tmp1[i] + tmp) & 8'hFF;
            tmp = s_tmp1[i];
            s_tmp1[i] = s_tmp1[j];
            s_tmp1[j] = tmp;
        end

        // PRGA to decrypt ct1
        i_local1 = 8'd0;
        j = 8'd0;
        len1 = ct1[0];
        expected_pt1[0] = ct1[0];
        for (k = 1; k <= len1; k = k + 1) begin
            i_local1 = (i_local1 + 8'd1) & 8'hFF;
            j = (j + s_tmp1[i_local1]) & 8'hFF;
            tmp = s_tmp1[i_local1];
            s_tmp1[i_local1] = s_tmp1[j];
            s_tmp1[j] = tmp;
            pad_index = (s_tmp1[i_local1] + s_tmp1[j]) & 8'hFF;
            pad = s_tmp1[pad_index];
            expected_pt1[k] = pad ^ ct1[k];
        end

        // key2
        key2 = 24'h000018;
        // KSA for key2
        for (i = 0; i < 256; i = i + 1) begin
            s_tmp2[i] = i[7:0];
        end
        j_local2 = 8'd0;
        for (i = 0; i < 256; i = i + 1) begin
            imod3 = i % 3;
            case (imod3)
                0: tmp = key2[23:16];
                1: tmp = key2[15:8];
                2: tmp = key2[7:0];
                default: tmp = 8'h00;
            endcase
            j_local2 = (j_local2 + s_tmp2[i] + tmp) & 8'hFF;
            tmp = s_tmp2[i];
            s_tmp2[i] = s_tmp2[j_local2];
            s_tmp2[j_local2] = tmp;
        end

        // PRGA to decrypt ct2
        i_local2 = 8'd0;
        j_local2 = 8'd0;
        len2 = ct2[0];
        expected_pt2[0] = ct2[0];
        for (k = 1; k <= len2; k = k + 1) begin
            i_local2 = (i_local2 + 8'd1) & 8'hFF;
            j_local2 = (j_local2 + s_tmp2[i_local2]) & 8'hFF;
            tmp = s_tmp2[i_local2];
            s_tmp2[i_local2] = s_tmp2[j_local2];
            s_tmp2[j_local2] = tmp;
            pad_index = (s_tmp2[i_local2] + s_tmp2[j_local2]) & 8'hFF;
            pad = s_tmp2[pad_index];
            expected_pt2[k] = pad ^ ct2[k];
        end
    end

    // test
    initial begin
        for (int attempt = 1; attempt <= 2; attempt = attempt + 1) begin
            $display("\n[%0t] Testing arc4, attempt %0d:", $time, attempt);

            // select key and ciphertext
            if (attempt == 1) begin
                ct_select = 1;
                key = 24'h1E4600;
            end else begin
                ct_select = 2;
                key = 24'h000018;
            end

            // reset
            rst_n = 1'b0;
            en    = 1'b0;
            $display("[%0t] Resetting RAMs", $time);
            repeat (5) @(posedge clk);
            //----------------------------------------------------------------------------------
            // initialize ct_mem with selected ciphertext (ct1 or ct2)
            RAM_init = 1'b1;
            wren_init = 1'b0;
            init_sel = 2'd0;
            repeat (1) @(posedge clk);
            if (ct_select == 1) begin
                // write ct1 into ct_mem
                write_len = ct1[0];
                for (int i = 0; i <= write_len; i = i + 1) begin
                    wrdata_init = ct1[i];
                    addr_init = i;
                    wren_init = 1'b1;
                    @(posedge clk);
                end
            end else begin
                // write ct2 into ct_mem
                write_len = ct2[0];
                for (int i = 0; i <= write_len; i = i + 1) begin
                    wrdata_init = ct2[i];
                    addr_init = i;
                    wren_init = 1'b1;
                    @(posedge clk);
                end
            end
            wren_init = 1'b0;
            @(posedge clk);

            // hand over RAM controls to DUT
            RAM_init = 1'b0;
            //-------------------------------------------------------------------------------------------
            rst_n = 1'b1;

            // wait for DUT to assert ready
            wait (rdy == 1'b1);
            $display("[%0t] DUT ready after reset", $time);
            repeat (5) @(posedge clk);
            assert (rdy == 1'b1)
            else $fatal("Test failed. rdy does not hold 5 cycles after reset.");

            // start arc4
            en = 1'b1;
            $display("[%0t] Starting arc4 (asserted en)", $time);
            @(posedge clk);
            en = 1'b0;

            // wait until writes complete (rdy is asserted)
            repeat (5) @(posedge clk); // avoid conflict with initial rdy signal
            wait (rdy == 1'b1);

            $display("[%0t] ARC4 writes complete, verifying pt memory", $time);

            // verify pt_mem matches expected_pt
            length_local = pt_mem[8'd0]; // DUT should have written length to pt[0]
            if (ct_select == 1) begin
                assert (length_local == expected_pt1[0])
                else $fatal("[%0t] Test failed: pt[0] = %0h, expected = %0h", $time, length_local, expected_pt1[0]);
                for (int i = 1; i <= length_local; i = i + 1) begin
                    assert (pt_mem[i] == expected_pt1[i])
                    else $fatal("[%0t] Test failed: pt[%0d] = %0h, expected = %0h", $time, i, pt_mem[i], expected_pt1[i]);
                end
            end else begin
                assert (length_local == expected_pt2[0])
                else $fatal("[%0t] Test failed: pt[0] = %0h, expected = %0h", $time, length_local, expected_pt2[0]);
                for (int i = 1; i <= length_local; i = i + 1) begin
                    assert (pt_mem[i] == expected_pt2[i])
                    else $fatal("[%0t] Test failed: pt[%0d] = %0h, expected = %0h", $time, i, pt_mem[i], expected_pt2[i]);
                end
            end

            assert (rdy == 1'b1)
            else $fatal("[%0t] Test failed. rdy not asserted after completion.", $time);

            repeat (5) @(posedge clk);
            $display("[%0t] Waiting for 5 cycles", $time);

            assert (rdy == 1'b1)
            else $fatal("[%0t] Test failed. rdy not asserted after completion.", $time);

            $display("[%0t] Attempt %0d complete.", $time, attempt);
            // $stop;
        end

        $display("\n[%0t] TEST PASSED", $time);
        $stop;
    end

endmodule: tb_rtl_arc4
