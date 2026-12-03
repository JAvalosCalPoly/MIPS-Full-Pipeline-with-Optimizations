module hazard_unit (
    input wire [4:0] id_ex_rt, if_id_rs, if_id_rt,
    input wire id_ex_memread,
    output wire stall
);

    assign stall = (id_ex_memread && (id_ex_rt != 5'd0)) && ((id_ex_rt == if_id_rs) || (id_ex_rt == if_id_rt));
endmodule