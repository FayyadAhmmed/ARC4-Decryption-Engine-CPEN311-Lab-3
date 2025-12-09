// This is a systemverilog module that runs ARC4 to decrypt a cyphertext
// Modified from task4 to include key_init and key_step to allow higher level module to specify which keys to check
// Modified from task4 to include ext_pt_addr and exp_pt_rddata to allow higher level module to read local pt_mem

`timescale 1ps / 1ps
`include "../task3/arc4.sv"

module crack(
    input  logic        clk,
    input  logic        rst_n,
    input  logic        en,
    output logic        rdy,
    output logic [23:0] key,
    output logic        key_valid,

    input  logic [23:0] key_init,
    input  logic [23:0] key_step,

    input  logic [7:0]  ext_pt_addr,
    output logic [7:0]  ext_pt_rddata,

    output logic [7:0]  ct_addr,
    input  logic [7:0]  ct_rddata
    );

    // internal signal definitions
    logic                  arc4_en;                      // en
    logic                  arc4_rdy;                     // rdy
    logic [7:0] pt_addr,   arc4_pt_addr,   arc4_ct_addr; // addr
    logic [7:0] pt_wrdata, arc4_pt_wrdata;               // wrdata
    logic       pt_wren,   arc4_pt_wren;                 // wren
    logic [7:0] pt_rddata;                               // rddata

    // register to determine whether key has wrapped
    logic [23:0] key_next;
    assign key_next = key + key_step;

    // state declaration
    typedef enum logic [3:0] {
        RESET,
        READY,
        SIGNAL_LENGTH,
        READ_LENGTH,
        INCREMENT_KEY,
        ARC4_START,
        ARC4_RUNNING,
        ARC4_DONE,
        SIGNAL_PT,
        CHECK_PT,
        FOUND
    } state_t;

    state_t curr_state, next_state;

    // counters to keep track of i when checking the pt_mem contents
    logic [7:0] i;

    // register to store length
    logic [7:0] length;

    // next state transition
    always_ff @(posedge clk) begin
        if(!rst_n) begin
            curr_state <= RESET;
        end else begin
            curr_state <= next_state;
        end
    end

    // state transition logic
    always_comb begin
        // hold current state by default
        next_state = curr_state;

        case (curr_state)
            // move to READY when ready
            RESET: begin
                if (arc4_rdy) next_state = READY;
                else next_state = RESET;
            end

            // wait for en input in READY state
            READY: begin
                if (en) next_state = SIGNAL_LENGTH;
                else next_state = READY;
            end

            // send signal to read the length of the ciphertext, move to READ_LENGTH
            SIGNAL_LENGTH: begin
                next_state = READ_LENGTH;
            end

            // read the length of the ciphertext, move to ARC4_START
            READ_LENGTH: begin
                next_state = ARC4_START;
            end

            // skipped the first time, otherwise increments key and moves to ARC4_START
            INCREMENT_KEY: begin
                next_state = ARC4_START;
            end

            // assert arc4_en for one cycle
            ARC4_START: begin
                next_state = ARC4_RUNNING;
            end

            // wait for arc4 to finish (wait until arc4_rdy)
            ARC4_RUNNING: begin
                if (arc4_rdy) next_state = ARC4_DONE;
                else next_state = ARC4_RUNNING;
            end

            // move to SIGNAL_PT to start checking text
            ARC4_DONE: begin
                next_state = SIGNAL_PT;
            end

            // send signal to read pt[i]
            SIGNAL_PT: begin
                next_state = CHECK_PT;
            end

            // check the plaintext to determine whether key is valid
            // if key is invalid, moves to next key (or if last key, then moves to READY)
            // if current character is valid, moves to next character
            // if current character is the last character, the key is valid, move to FOUND
            CHECK_PT: begin
                if (!(pt_rddata >= 8'h20 && pt_rddata <= 8'h7e)) begin // key invalid
                    if (key_next < key) next_state = READY;            // keys exhausted, key not found
                    else next_state = INCREMENT_KEY;                   // move to next key
                end else begin                                         // current character valid
                    if (i == length) next_state = FOUND;               // last character valid, key found
                    else next_state = SIGNAL_PT;                       // move to next character
                end
            end

            // key found, move to READY
            FOUND: begin
                next_state = READY;
            end

            default: ;
        endcase
    end

    // counter and key_valid logic
    always_ff @(posedge clk) begin
        if (!rst_n) begin
            // reset all counters and registers
            i <= 8'd1;
            length <= 8'd0;
            key <= 24'h000000;
            key_valid <= 1'b0;
        end else begin
            case (curr_state)

                // reset all counters
                READY: begin
                    i <= 8'd1;
                end

                // send signal to read length, deassert key_valid, set key to key_init
                SIGNAL_LENGTH: begin
                    key_valid <= 1'b0;
                    key <= key_init;
                end

                // ct_rddata now contains length, read into length
                READ_LENGTH: begin
                    length <= ct_rddata;
                end

                // increment the key by key_step, reset i
                INCREMENT_KEY: begin
                    key <= key + key_step;
                    i <= 8'd1;
                end

                // send signal to read pt[i]
                SIGNAL_PT: ;

                // pt_rddata now contains pt[i], combinationally check if valid ascii
                // increment i
                CHECK_PT: begin
                    i <= i + 8'd1;
                end

                // key found, set key_valid
                FOUND: begin
                    key_valid <= 1'b1;
                end

                default: ;
            endcase
        end
    end

    // output logic
    always_comb begin

        // default
        rdy       = 1'b0;
        arc4_en   = 1'b0;
        ct_addr   = 8'b0;
        pt_addr   = 8'b0;
        pt_wrdata = 8'b0;
        pt_wren   = 1'b0;
        ext_pt_rddata = 8'b0;

        case (curr_state)

            // assert rdy, let external driver access local pt_mem
            READY: begin
                rdy = 1'b1;
                pt_addr = ext_pt_addr;
                ext_pt_rddata = pt_rddata;
            end

            // send signal to read ct[0]
            SIGNAL_LENGTH: begin
                ct_addr = 8'b0;
            end

            // ct_rddata now contains length, read into length
            READ_LENGTH: ;

            // increment key
            INCREMENT_KEY: ;

            // assert arc4_en for one cycle
            ARC4_START: begin
                arc4_en = 1'b1;
            end

            // pt_mem and ct_mem controlled by ARC4
            ARC4_RUNNING: begin
                ct_addr   = arc4_ct_addr;
                pt_addr   = arc4_pt_addr;
                pt_wrdata = arc4_pt_wrdata;
                pt_wren   = arc4_pt_wren;
            end

            // arc4 done
            ARC4_DONE: ;

            // send signal to read pt[i]
            SIGNAL_PT: begin
                pt_addr = i;
            end

            // pt_rddata now contains pt[i], validity checked in state transition logic
            CHECK_PT: ;

            // key found, key_valid asserted in counter and key_valid logic
            FOUND: ;

            default: ;
        endcase
    end

    // this memory must have the length-prefixed plaintext if key_valid
    pt_mem pt(
        .address(pt_addr),
        .clock  (clk),
        .data   (pt_wrdata),
        .wren   (pt_wren),
        .q      (pt_rddata)
        );

    arc4 a4(
        .clk       (clk),
        .rst_n     (rst_n),
        .en        (arc4_en),
        .rdy       (arc4_rdy),
        .key       (key),
        .ct_addr   (arc4_ct_addr),
        .ct_rddata (ct_rddata),
        .pt_addr   (arc4_pt_addr),
        .pt_rddata (pt_rddata),
        .pt_wrdata (arc4_pt_wrdata),
        .pt_wren   (arc4_pt_wren)
        );

endmodule: crack
