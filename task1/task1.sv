// This is a top level systemverilog module driving init and s-mem

`timescale 1ps / 1ps

module task1(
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
    logic       clk;
    logic       rst_n;
    logic       en;
    logic       rdy;
    logic [7:0] addr;
    logic [7:0] wrdata;
    logic       wren;
    logic [7:0] rddata;

    assign clk   = CLOCK_50;
    assign rst_n = KEY[3];

    // state declaration
    typedef enum logic [1:0] {
        RESET,
        READY_TO_INIT,
        INIT_RUNNING,
        INIT_DONE
    } state_t;

    state_t curr_state, next_state;

    // next state transition
    always_ff @(posedge CLOCK_50) begin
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

            // move to initialise when rdy
            RESET: begin
                if (rdy) next_state = READY_TO_INIT;
                else next_state = RESET;
            end

            // assert en for one cycle
            READY_TO_INIT: begin
                next_state = INIT_RUNNING;
            end

            // wait for init to finish (wait until rdy)
            INIT_RUNNING: begin
                if (rdy) next_state = INIT_DONE;
                else next_state = INIT_RUNNING;
            end

            // initialisation complete
            INIT_DONE: begin
                next_state = INIT_DONE;
            end

            default: ;
        endcase
    end

    // en logic
    always_comb begin

        // default
        en = 1'b0;

        case (curr_state)
            READY_TO_INIT: en = 1'b1;
            default: ;
        endcase
    end

    s_mem s(
        .address(addr),
        .clock  (clk),
        .data   (wrdata),
        .wren   (wren),
        .q      (rddata)
        );

    init init(
        .clk    (clk),
        .rst_n  (rst_n),
        .en     (en),
        .rdy    (rdy),
        .addr   (addr),
        .wrdata (wrdata),
        .wren   (wren)
        );

    // turn off all HEX outputs, LEDR[0] lights up when init is done
    assign HEX0 = 7'b1111111;
    assign HEX1 = 7'b1111111;
    assign HEX2 = 7'b1111111;
    assign HEX3 = 7'b1111111;
    assign HEX4 = 7'b1111111;
    assign HEX5 = 7'b1111111;
    assign LEDR [9:1] = 9'b0;
    assign LEDR [0] = curr_state == INIT_DONE ? 1'b1 : 1'b0;

endmodule: task1
