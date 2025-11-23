`timescale 1ps / 1ps

module task1(
    input logic CLOCK_50,
    input logic [3:0] KEY,
    input logic [9:0] SW,
    output logic [6:0] HEX0,
    output logic [6:0] HEX1,
    output logic [6:0] HEX2,
    output logic [6:0] HEX3,
    output logic [6:0] HEX4,
    output logic [6:0] HEX5,
    output logic [9:0] LEDR
    );

    // internal signal definitions
    logic rst_n;
    logic [7:0] address;
    logic [7:0] wrdata;
    logic wren;
    logic [7:0] q;
    logic en;
    logic rdy;

    assign rst_n = KEY[3];

    // state declaration
    typedef enum logic [1:0] {
        RESET,
        READY_TO_INIT,
        INIT_RUNNING,
        INIT_DONE
    } state_t;

    state_t currState, nextState;

    // next state transition
    always_ff @(posedge CLOCK_50) begin
        if(!rst_n) begin
            currState <= RESET;
        end else begin
            currState <= nextState;
        end
    end

    // state transition logic
    always_comb begin
        unique case (currState)

            // move to initialise when rdy
            RESET: begin
                if (rdy) nextState = READY_TO_INIT;
                else nextState = RESET;
            end

            // assert en for one cycle
            READY_TO_INIT: begin
                nextState = INIT_RUNNING;
            end

            // wait for init to finish (wait until rdy)
            INIT_RUNNING: begin
                if (rdy) nextState = INIT_DONE;
                else nextState = INIT_RUNNING;
            end

            // initialisation complete
            INIT_DONE: begin
                nextState = INIT_DONE;
            end

            default: nextState = currState;
        endcase
    end

    // output logic
    always_comb begin
        en = 1'b0; // default
        unique case (currState)
            RESET:         en = 1'b0;
            READY_TO_INIT: en = 1'b1;
            INIT_RUNNING:  en = 1'b0;
            INIT_DONE:     en = 1'b0;
            default:       en = 1'b0;
        endcase
    end

    s_mem s(
        .address(address),
        .clock  (CLOCK_50),
        .data   (wrdata),
        .wren   (wren),
        .q      (q)
        );

    init init(
        .clk    (CLOCK_50),
        .rst_n  (rst_n),
        .en     (en),
        .rdy    (rdy),
        .addr   (address),
        .wrdata (wrdata),
        .wren   (wren)
        );

    // turn off all HEX outputs, display rdy on LEDR(0)
    assign HEX0 = 7'b1111111;
    assign HEX1 = 7'b1111111;
    assign HEX2 = 7'b1111111;
    assign HEX3 = 7'b1111111;
    assign HEX4 = 7'b1111111;
    assign HEX5 = 7'b1111111;
    assign LEDR [9:1] = 9'b0;
    assign LEDR [0] = currState == INIT_DONE ? rdy : 1'd0;

endmodule: task1
