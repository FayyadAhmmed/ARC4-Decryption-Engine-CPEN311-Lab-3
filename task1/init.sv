`timescale 1ps / 1ps

module init(
    input logic clk,
    input logic rst_n,
    input logic en,
    output logic rdy,
    output logic [7:0] addr,
    output logic [7:0] wrdata,
    output logic wren
    );

    // state declaration
    typedef enum logic [1:0] {
        READY,
        INITIALISING,
        RESET
    } state_t;

    state_t currState, nextState;

    // counter to keep track of address
    logic [7:0] i;

    // next state transition
    always_ff @(posedge clk) begin
        if(!rst_n) begin
            currState <= RESET;
        end else begin
            currState <= nextState;
        end
    end

    // state transition logic
    always_comb begin
        case (currState)

            // wait for en input in READY state
            READY: begin
                if (en) nextState = INITIALISING;
                else nextState = READY;
            end

            // finish initialising
            INITIALISING: begin
                if (i == 8'd255) nextState = READY;
                else nextState = INITIALISING;
            end

            // stops initialising and gets ready
            RESET: begin
                nextState = READY;
            end

            default: nextState = READY;
        endcase
    end

    // counter logic
    always_ff @(posedge clk) begin
        if (!rst_n) begin
            i <= 8'd0;
        end else begin
            unique case (currState)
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

        case (currState)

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
