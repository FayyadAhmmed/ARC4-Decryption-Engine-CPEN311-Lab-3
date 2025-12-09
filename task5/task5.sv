// This is a top level systemverilog module driving doublecrack

`timescale 1ps / 1ps
`include "sseg.sv"

module task5(
    input  logic       CLOCK_50,
    input  logic [3:0] KEY,
    input  logic [9:0] SW,
    output logic [6:0] HEX0,
    output logic [6:0] HEX1,
    output logic [6:0] HEX2,
    output logic [6:0] HEX3,
    output logic [6:0] HEX4,
    output logic [6:0] HEX5,
    output logic [9:0] LEDR
    );

    // internal signal definitions
    logic        clk;               // clk
    logic        rst_n;             // rst_n
    logic        en;                // en
    logic        rdy;               // rdy
    logic [7:0]         ct_addr;    // addr
    logic [7:0]         ct_rddata;  // rddata
    logic [23:0] key;               // key
    logic        key_valid;

    assign clk = CLOCK_50;
    assign rst_n = KEY[3];

    // state declaration
    typedef enum logic [1:0] {
        RESET,
        CRACK_START,
        CRACK_RUNNING,
        CRACK_DONE
    } state_t;

    state_t curr_state, next_state;

    // 7 segment display variables
    logic [6:0] hex0, hex1, hex2, hex3, hex4, hex5;
    localparam logic [6:0] DASH  = 7'b0111111; // ------
    localparam logic [6:0] BLANK = 7'b1111111; // blank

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

            // move to CRACK_START when rdy
            RESET: begin
                if (rdy) next_state = CRACK_START;
                else next_state = RESET;
            end

            // assert en for one cycle
            CRACK_START: begin
                next_state = CRACK_RUNNING;
            end

            // wait for crack to finish (wait until rdy)
            CRACK_RUNNING: begin
                if (rdy) next_state = CRACK_DONE;
                else next_state = CRACK_RUNNING;
            end

            // crack complete, display results
            CRACK_DONE: begin
                next_state = CRACK_DONE;
            end

            default: ;
        endcase
    end

    // en logic
    always_comb begin

        // default
        en = 1'b0;

        case (curr_state)
            CRACK_START: en = 1'b1;
            default: ;
        endcase
    end

    // 7 segment display logic
    always_comb begin

        // default
        HEX0 = BLANK;
        HEX1 = BLANK;
        HEX2 = BLANK;
        HEX3 = BLANK;
        HEX4 = BLANK;
        HEX5 = BLANK;

        case (curr_state)
            CRACK_DONE: begin
                if (key_valid) begin
                    HEX0 = hex0;
                    HEX1 = hex1;
                    HEX2 = hex2;
                    HEX3 = hex3;
                    HEX4 = hex4;
                    HEX5 = hex5;
                end else begin
                    HEX0 = DASH;
                    HEX1 = DASH;
                    HEX2 = DASH;
                    HEX3 = DASH;
                    HEX4 = DASH;
                    HEX5 = DASH;
                end
            end
            default: ;
        endcase
    end

    ct_mem ct(
        .address(ct_addr),
        .clock  (clk),
        .data   (8'b0),
        .wren   (1'b0),
        .q      (ct_rddata)
        );

    doublecrack dc(
        .clk       (clk),
        .rst_n     (rst_n),
        .en        (en),
        .rdy       (rdy),
        .key       (key),
        .key_valid (key_valid),
        .ct_addr   (ct_addr),
        .ct_rddata (ct_rddata)
        );

    sseg sseg1(
        .hex_in  (key[23:20]),
        .hex_out (hex5)
        );

    sseg sseg2(
        .hex_in  (key[19:16]),
        .hex_out (hex4)
        );

    sseg sseg3(
        .hex_in  (key[15:12]),
        .hex_out (hex3)
        );

    sseg sseg4(
        .hex_in  (key[11:8]),
        .hex_out (hex2)
        );

    sseg sseg5(
        .hex_in  (key[7:4]),
        .hex_out (hex1)
        );

    sseg sseg6(
        .hex_in  (key[3:0]),
        .hex_out (hex0)
        );

    // LEDR[0] lights up when crack is done, LEDR[1] lights up when crack is running
    assign LEDR [9:2] = 8'b0;
    assign LEDR [1] = curr_state == CRACK_RUNNING ? 1'b1 : 1'b0;
    assign LEDR [0] = curr_state == CRACK_DONE    ? 1'b1 : 1'b0;

endmodule: task5
