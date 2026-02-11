module fsm (input logic clk, input logic sres, input logic din, output logic dout, output logic [1:0] state); // detect 101 with overlapping
  parameter A=2'b00, B=2'b01, C=2'b10;
  logic [1:0] next_state, current_state;
  
  always @ (posedge clk)  begin
    if(sres) begin
      current_state<=A;
    end
    else begin
      current_state<=next_state;
    end
  end
  
  always @ (*) begin
    case(current_state)
      A: next_state= din?B:A;
      B: next_state=din?B:C;
      C: next_state=din?B:A;
      default: next_state=A;
    endcase
  end
  
  assign state=current_state;
  assign dout=(din?(current_state==C):1'b0);
  
endmodule
    
      