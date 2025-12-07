// This is a systemverilog module that performs the first step of
// ARC4 decryption (initialising s-mem with value i at address i)

`timescale 1ps / 1ps

module init(
    input  logic       clk,
    input  logic       rst_n,
    input  logic       en,
    output logic       rdy,
    output logic [7:0] addr,
    output logic [7:0] wrdata,
    output logic       wren
    );

    // state declaration
    typedef enum logic [1:0] {
        READY,
        INITIALISING,
        RESET
    } state_t;

    state_t curr_state, next_state;

    // counter to keep track of address
    logic [7:0] i;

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

            // wait for en input in READY state
            READY: begin
                if (en) next_state = INITIALISING;
                else next_state = READY;
            end

            // finish initialising
            INITIALISING: begin
                if (i == 8'd255) next_state = READY;
                else next_state = INITIALISING;
            end

            // stops initialising and gets ready
            RESET: begin
                next_state = READY;
            end

            default: ;
        endcase
    end

    // counter logic (moves position forward by 1 in each step when initialising)
    always_ff @(posedge clk) begin
        if (!rst_n) begin
            i <= 8'd0;
        end else begin
            unique case (curr_state)
                READY:        i <= 8'd0;
                INITIALISING: i <= i + 8'd1;
                RESET:        i <= 8'd0;
                default:      i <= 8'd0;
            endcase
        end
    end

    // output logic
    always_comb begin
        // default
        rdy    = 1'b0;
        addr   = 8'b0; // value does not matter
        wrdata = 8'b0; // value does not matter
        wren   = 1'b0;

        case (curr_state)

            // assert rdy
            READY: begin
                rdy    = 1'b1;
                wren   = 1'b0;
            end

            // deassert rdy, write to memory
            INITIALISING: begin
                rdy    = 1'b0;
                addr   = i;
                wrdata = i;
                wren   = 1'b1;
            end

            // deassert rdy
            RESET: begin
                rdy    = 1'b0;
                wren   = 1'b0;
            end

            default: begin
                rdy    = 1'b0;
                addr   = 8'b0; // value does not matter
                wrdata = 8'b0; // value does not matter
                wren   = 1'b0;
            end
        endcase
    end

endmodule: init
