`timescale 1ns / 1ps
// Generated-interface command wrapper around the systolic array.
module cmd_mat4x4 (
  input  logic clk,
  input  logic rst,
  input  logic start,
  input  logic signed [7:0] req_a [0:15],
  input  logic signed [7:0] req_b [0:15],
  output logic signed [31:0] resp_result [0:15],
  output logic done,
  output logic [7:0] status
);
  systolic_4x4 u_sys (
    .clk(clk),
    .rst(rst),
    .start(start),
    .a(req_a),
    .b(req_b),
    .c(resp_result),
    .done(done)
  );
  assign status = 8'h00;
endmodule
