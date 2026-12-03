`timescale 1ns / 1ps
// 4x4 output-stationary systolic matrix multiplier.
//
// A row i is injected at the left at time k+i; B column j is injected at the
// top at time k+j. PE(i,j) therefore sees A[i][k] and B[k][j] at time k+i+j.
module systolic_4x4 (
  input  logic clk,
  input  logic rst,
  input  logic start,
  input  logic signed [7:0] a [0:15],
  input  logic signed [7:0] b [0:15],
  output logic signed [31:0] c [0:15],
  output logic done
);
  typedef enum logic [2:0] {IDLE, CLEAR, RUN, CAPTURE, DONE} state_t;
  state_t state;
  logic [3:0] t;
  logic clear;

  // Horizontal A wires [row][column], vertical B wires [row][column].
  logic signed [7:0] a_wire [0:3][0:4]; // 3 vector staggered by column
  logic signed [7:0] b_wire [0:4][0:3]; // 3 vector staggered by row
  logic signed [31:0] acc [0:3][0:3]; // all the accumulators


  // this part is literally the definition of the systolic array algorithm
  // it represents the sliding action directly and everything else is just
  // taking the output of these hardware bindings of the pe module
  genvar gi, gj;
  generate
    for (gi = 0; gi < 4; gi++) begin : g_row
      for (gj = 0; gj < 4; gj++) begin : g_col
        pe u_pe (
          .clk(clk),
          .rst(rst),
          .clear(clear),
          .a_in(a_wire[gi][gj]),
          .b_in(b_wire[gi][gj]),
          .a_out(a_wire[gi][gj+1]),// a element is slid on same row, but next column
          .b_out(b_wire[gi+1][gj]),// b element is slid down, so next row but same column
          .acc(acc[gi][gj])
        );
      end
    end
  endgenerate

  // again this is all just driving code for the above

  // this block essentially encodes the timing that each
  // block is assigned. A[i][k] enters row i at time k + i,
  // so at time t, k = t - i... Likewise for B but on columns
  always_comb begin
    // here we assign each boundary to 0
    // this avoids latches because the
    // assignments we do in comb always need
    // to happen, otherwise latch is inferred
    for (int i = 0; i < 4; i++) a_wire[i][0] = 8'sd0;
    for (int j = 0; j < 4; j++) b_wire[0][j] = 8'sd0;
    if (state == RUN) begin
      for (int i = 0; i < 4; i++)
        if (t >= i && t < i + 4) a_wire[i][0] = a[i*4 + (t-i)];
      for (int j = 0; j < 4; j++)
        if (t >= j && t < j + 4) b_wire[0][j] = b[(t-j)*4 + j];
    end
  end


  // this just assigns each acc to the output array c
  // but c is just not a packed 2D array like acc
  // because we are doing this over serial
  always_comb begin
    for (int i = 0; i < 4; i++)
      for (int j = 0; j < 4; j++)
        c[i*4+j] = acc[i][j];
  end

  // the main state driver
  always_ff @(posedge clk) begin
    if (rst) begin
      state <= IDLE;
      t <= '0;
      clear <= 1'b0;
      done <= 1'b0;
    end else begin
      done <= 1'b0;
      case (state)
        IDLE: if (start) begin
          clear <= 1'b1;
          t <= '0;
          state <= CLEAR;
        end
        CLEAR: begin
          // this is so we can give pe a clk pulse to
          // do clear in itself to clear product from
          // a previous operation (note acc and product
          // is cleared in pe)
          clear <= 1'b0;
          state <= RUN;
        end
        RUN: begin
          // so 9 operations to go before capture
          // note there are only 8 slides/operations,
          // but only after the 9th is pe finished
          // (the next clk pulse after the last op)
          if (t == 4'd9) state <= CAPTURE;
          // so if pe is not done, then just inc
          else t <= t + 1'b1;
        end
        CAPTURE: begin
          done <= 1'b1;
          state <= DONE;
        end
        DONE: state <= IDLE;
        default: state <= IDLE;
      endcase
    end
  end
endmodule
