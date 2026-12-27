// Board-only I2S observation buffer. Samples synchronized digital inputs on
// rising BCK edges. The host supplies role indices from the discovery record.
module i2s_capture (
    input wire clk, rst_n,
    input wire [7:0] pins,
    input wire arm,
    input wire [8:0] roles, // {clock[2:0], select[2:0], data[2:0]}
    input wire [5:0] rd_idx,
    output reg [15:0] rd_data
);
    reg [7:0] sync1, sync2;
    reg bck_prev, active, done;
    reg [8:0] count;
    reg [31:0] ticks, first_tick, span;
    reg [13:0] shift;
    reg [15:0] words [0:31];
    wire bck = sync2[roles[8:6]];
    wire ws = sync2[roles[5:3]];
    wire din = sync2[roles[2:0]];

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            sync1 <= 0;
            sync2 <= 0;
            bck_prev <= 0;
            active <= 0;
            done <= 0;
            count <= 0;
            ticks <= 0;
            first_tick <= 0;
            span <= 0;
            shift <= 0;
        end else begin
            sync1 <= pins;
            sync2 <= sync1;
            bck_prev <= bck;
            if (arm) begin
                active <= 1;
                done <= 0;
                count <= 0;
                ticks <= 0;
                span <= 0;
                shift <= 0;
            end else if (active) begin
                ticks <= ticks + 1'b1;
                if (bck && !bck_prev) begin
                    if (count == 0) first_tick <= ticks;
                    shift <= {shift[11:0], ws, din};
                    if (count[2:0] == 3'd7)
                        words[count[7:3]] <= {shift, ws, din};
                    if (count == 9'd255) begin
                        span <= ticks - first_tick;
                        active <= 0;
                        done <= 1;
                    end else count <= count + 1'b1;
                end
            end
        end
    end

    always @* begin
        case (rd_idx)
            6'd32: rd_data = {done, active, 5'b0, count};
            6'd33: rd_data = span[15:0];
            6'd34: rd_data = span[31:16];
            default: rd_data = rd_idx < 32 ? words[rd_idx[4:0]] : 16'h0000;
        endcase
    end
endmodule
