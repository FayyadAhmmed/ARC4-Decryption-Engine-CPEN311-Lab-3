`timescale 1ps / 1ps

module ksa(
    input logic clk,
    input logic rst_n,
    input logic en,
    output logic rdy,
    input logic [23:0] key,
    output logic [7:0] addr,
    input logic [7:0] rddata,
    output logic [7:0] wrdata,
    output logic wren
    );

    // state declaration
    typedef enum logic [2:0] {
        READY,
        READ_I,
        READ_J,
        WRITE_I,
        WRITE_J,
        RESET
    } state_t;

    state_t currState, nextState;

    // counters and registers
    logic [7:0] i, j, new_j, temp_i, temp_j, key_byte;
    logic [1:0] imod3;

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
                if (en) nextState = READ_I;
                else nextState = READY;
            end

            // send signal to read s[i], move to READ_J
            READ_I: begin
                nextState = READ_J;
            end

            // read s[i], send signal to read s[j], move to WRITE_I
            READ_J: begin
                nextState = WRITE_I;
            end

            // read s[i], calculate j, send signal to write s[i], move to WRITE_J
            WRITE_I: begin
                nextState = WRITE_J;
            end

            // send signal to write s[j], check if i is 255, if not, repeat cycle from READ_I
            WRITE_J: begin
                if (i == 8'd255) nextState = READY;
                else nextState = READ_I;
            end

            // stop any running process and get ready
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
            j <= 8'd0;
            temp_i <= 8'd0;
            temp_j <= 8'd0;
            imod3 <= 2'd0;
        end else begin
            case (currState)

                // send signal to read s[i]
                READ_I: ;

                // rddata now contains s[i], read into temp_i; update j to new_j
                READ_J: begin
                    temp_i <= rddata;
                    j <= new_j;
                end

                // rddata now contains s[j], read into temp_j
                WRITE_I: begin
                    temp_j <= rddata;
                end

                // update i
                WRITE_J: begin
                    i <= i + 8'd1;
                    if (imod3 == 2'd2) imod3 <= 2'd0;
                    else imod3 <= imod3 + 2'd1;
                end

                default: begin
                    i <= 8'd0;
                    j <= 8'd0;
                    temp_i <= 8'd0;
                    temp_j <= 8'd0;
                    imod3 <= 2'd0;
                end

            endcase
        end
    end

    // key_byte logic
    always_comb begin
        case (imod3)
            2'd2: key_byte = key[7:0];
            2'd1: key_byte = key[15:8];
            2'd0: key_byte = key[23:16];
            default: key_byte = 8'd0;
        endcase
    end

    // new_j logic (only valid in READ_J state)
    always_comb begin
        if (currState == READ_J) new_j = (j + rddata + key_byte) & 8'hFF; // from the formula given
        else new_j = 8'd0;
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
                rdy = 1'b1;
            end

            // send signal to read s[i]
            READ_I: begin
                addr = i;
            end

            // send signal to read s[new_j]
            READ_J: begin
                addr = new_j;
            end

            // send signal to write s[i] with s[new_j]
            WRITE_I: begin
                addr = i;
                // wrdata = temp_j; // temp_j is not initialised yet (will be next cycle)
                wrdata = rddata; // this is s[j]
                wren = 1'b1;
            end

            // send signal to write s[j] with s[i] (by this time, j = new_j, and temp_i = s[i])
            WRITE_J: begin
                addr = j;
                wrdata = temp_i;
                wren = 1'b1;
            end

            default: begin
                rdy    = 1'b0;
                addr   = 8'b0; // value does not matter
                wrdata = 8'b0; // value does not matter
                wren   = 1'b0;
            end
        endcase

    end

endmodule: ksa
