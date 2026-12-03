module mux3(
    input  wire [31:0] a,   // regfile
    input  wire [31:0] b,   // MEM/WB
    input  wire [31:0] c,   // EX/MEM
    input  wire [1:0]  sel,
    output wire [31:0] y
);
    assign y = (sel == 2'b10) ? c :
               (sel == 2'b01) ? b : a;
endmodule