module pc (
    input  wire        clk,
    input  wire        rst,
    input  wire [31:0] pc_in,
    input wire not_hazard,
    output reg  [31:0] pc_out
);

    always @(posedge clk) begin
        if (rst)
            pc_out <= 32'd0;
        else if (not_hazard)
            pc_out <= pc_in;
    end

endmodule