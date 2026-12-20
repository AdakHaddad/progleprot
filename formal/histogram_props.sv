module histogram_props #(
    parameter IDX_W = 4,
    parameter CNT_W = 4
) (
    input wire             clk,
    input wire             rst_n,
    input wire             clear,
    input wire             inc_valid,
    input wire [IDX_W-1:0] inc_idx,
    input wire [IDX_W-1:0] rd_idx
);
    localparam [CNT_W-1:0] SAT = {CNT_W{1'b1}};
    wire [CNT_W-1:0] rd_data;

    histogram #(.IDX_W(IDX_W), .CNT_W(CNT_W)) dut (
        .clk(clk),
        .rst_n(rst_n),
        .clear(clear),
        .inc_valid(inc_valid),
        .inc_idx(inc_idx),
        .rd_idx(rd_idx),
        .rd_data(rd_data)
    );

    reg f_past_valid = 1'b0;
    always @(posedge clk) f_past_valid <= 1'b1;

    // Track one arbitrary constant index for saturation check
    (* anyconst *) reg [IDX_W-1:0] k_idx;
    always @(*) assume(rd_idx == k_idx);

    always @(posedge clk) begin
        if (f_past_valid && !$past(rst_n)) begin
            // Reset clears bin count
            assert(rd_data == {CNT_W{1'b0}});
        end else if (f_past_valid && $past(rst_n) && rst_n) begin
            if ($past(clear)) begin
                assert(rd_data == {CNT_W{1'b0}});
            end else if ($past(rd_data) == SAT && $past(inc_valid) && $past(inc_idx) == k_idx) begin
                // Saturating counter must never wrap to 0
                assert(rd_data == SAT);
            end else if ($past(inc_valid) && $past(inc_idx) == k_idx) begin
                assert(rd_data == $past(rd_data) + 1'b1);
            end else begin
                assert(rd_data == $past(rd_data));
            end
        end
    end
endmodule
