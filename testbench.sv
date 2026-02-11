`timescale 1ns/1ps
import uvm_pkg::*;
`include "uvm_macros.svh"

////////////////////////////////////////////////////////////
// DUT: 101 Overlapped Sequence Detector
////////////////////////////////////////////////////////////
module fsm_101 (
  input  logic clk,
  input  logic sres,
  input  logic din,
  output logic dout,
  output logic [1:0] state
);

  typedef enum logic [1:0] {
    S0 = 2'b00,
    S1 = 2'b01,
    S2 = 2'b10
  } state_t;

  state_t current, next;

  assign state = current;

  always_ff @(posedge clk) begin
    if (sres)
      current <= S0;
    else
      current <= next;
  end

  always_comb begin
    next = current;
    dout = 0;

    case (current)
      S0: if (din) next = S1;
      S1: if (!din) next = S2;
          else      next = S1;
      S2: begin
            if (din) begin
              next = S1;     // overlapped
              dout = 1;
            end
            else next = S0;
          end
    endcase
  end
endmodule

////////////////////////////////////////////////////////////
// Interface
////////////////////////////////////////////////////////////
interface fsm_if(input logic clk);
  logic sres;
  logic din;
  logic dout;
  logic [1:0] state;
endinterface

////////////////////////////////////////////////////////////
// Transaction
////////////////////////////////////////////////////////////
class fsm_txn extends uvm_sequence_item;
  rand bit din;
  rand bit sres;
  bit dout;
  bit [1:0] state;

  `uvm_object_utils(fsm_txn)

  function new(string name="fsm_txn");
    super.new(name);
  endfunction
endclass

////////////////////////////////////////////////////////////
// Sequence
////////////////////////////////////////////////////////////
class fsm_sequence extends uvm_sequence #(fsm_txn);
  `uvm_object_utils(fsm_sequence)

  function new(string name="fsm_sequence");
    super.new(name);
  endfunction

  task body();
    fsm_txn txn;
    int pattern[7] = '{1,0,1,0,1,0,0};

    // Reset
    txn = fsm_txn::type_id::create("txn");
    txn.sres = 1; txn.din = 0;
    start_item(txn); finish_item(txn);

    // Deassert reset
    txn = fsm_txn::type_id::create("txn");
    txn.sres = 0; txn.din = 0;
    start_item(txn); finish_item(txn);

    // Random traffic
    repeat (5) begin
      txn = fsm_txn::type_id::create("txn");
      txn.sres = 0;
      txn.din  = $urandom_range(0,1);
      start_item(txn); finish_item(txn);
    end

    // Force 10101
    foreach(pattern[i]) begin
      txn = fsm_txn::type_id::create("txn");
      txn.sres = 0;
      txn.din  = pattern[i];
      start_item(txn); finish_item(txn);
    end
    
    repeat (10) begin
      txn = fsm_txn::type_id::create("txn");
      txn.sres = 0;
      txn.din  = $urandom_range(0,1);
      start_item(txn); finish_item(txn);
    end
  endtask
endclass

////////////////////////////////////////////////////////////
// Sequencer
////////////////////////////////////////////////////////////
class fsm_sequencer extends uvm_sequencer #(fsm_txn);
  `uvm_component_utils(fsm_sequencer)
  function new(string name, uvm_component parent);
    super.new(name,parent);
  endfunction
endclass

////////////////////////////////////////////////////////////
// Driver
////////////////////////////////////////////////////////////
class fsm_driver extends uvm_driver #(fsm_txn);
  `uvm_component_utils(fsm_driver)

  virtual fsm_if vif;

  function new(string name, uvm_component parent);
    super.new(name,parent);
  endfunction

  function void build_phase(uvm_phase phase);
    if(!uvm_config_db#(virtual fsm_if)::get(this,"","vif",vif))
      `uvm_fatal("DRV","No interface")
  endfunction

  task run_phase(uvm_phase phase);
    fsm_txn txn;
    forever begin
      seq_item_port.get_next_item(txn);
      vif.sres <= txn.sres;
      vif.din  <= txn.din;
      @(posedge vif.clk);
      seq_item_port.item_done();
    end
  endtask
endclass

////////////////////////////////////////////////////////////
// Monitor + Functional Coverage
////////////////////////////////////////////////////////////
class fsm_monitor extends uvm_monitor;
  `uvm_component_utils(fsm_monitor)

  virtual fsm_if vif;
  uvm_analysis_port #(fsm_txn) ap;

  typedef enum logic [1:0] {
    S0 = 2'b00,
    S1 = 2'b01,
    S2 = 2'b10
  } state_t;

  // Declare handle only
  covergroup cg;

    coverpoint vif.state {
      bins s0 = {S0};
      bins s1 = {S1};
      bins s2 = {S2};
    }

    coverpoint vif.state {
      bins s0_s1 = (S0 => S1);
      bins s1_s2 = (S1 => S2);
      bins s2_s1 = (S2 => S1);
      bins s2_s0 = (S2 => S0);
    }

    coverpoint vif.dout {
      bins detect = {1};
    }

//     cross vif.state, vif.dout;

  endgroup

  function new(string name, uvm_component parent);
    super.new(name,parent);
    ap = new("ap",this);

    // Construct covergroup HERE
    cg = new;
  endfunction

  function void build_phase(uvm_phase phase);
    if(!uvm_config_db#(virtual fsm_if)::get(this,"","vif",vif))
      `uvm_fatal("MON","No interface")
  endfunction

  task run_phase(uvm_phase phase);
    fsm_txn txn;
    forever begin
      @(posedge vif.clk);

      cg.sample();   // manual sampling

      txn = fsm_txn::type_id::create("txn");
      txn.din   = vif.din;
      txn.sres  = vif.sres;
      txn.dout  = vif.dout;
      txn.state = vif.state;
      ap.write(txn);
    end
  endtask
    
    function void extract_phase(uvm_phase phase);
  super.extract_phase(phase);
  `uvm_info("COV",
    $sformatf("FSM Coverage = %0.2f%%", cg.get_coverage()),
    UVM_NONE)
      
//       cg.print();
endfunction

endclass


////////////////////////////////////////////////////////////
// Scoreboard
////////////////////////////////////////////////////////////
class fsm_scoreboard extends uvm_component;
  `uvm_component_utils(fsm_scoreboard)

  uvm_analysis_imp #(fsm_txn,fsm_scoreboard) imp;

  function new(string name, uvm_component parent);
    super.new(name,parent);
    imp = new("imp",this);
  endfunction

  function void write(fsm_txn txn);
    `uvm_info("SB",
      $sformatf("din=%0b sres=%0b dout=%0b state=%0b",
      txn.din,txn.sres,txn.dout,txn.state),
      UVM_LOW)
  endfunction
endclass

////////////////////////////////////////////////////////////
// Agent
////////////////////////////////////////////////////////////
class fsm_agent extends uvm_agent;
  `uvm_component_utils(fsm_agent)

  fsm_sequencer sqr;
  fsm_driver drv;
  fsm_monitor mon;

  function new(string name, uvm_component parent);
    super.new(name,parent);
  endfunction

  function void build_phase(uvm_phase phase);
    sqr = fsm_sequencer::type_id::create("sqr",this);
    drv = fsm_driver::type_id::create("drv",this);
    mon = fsm_monitor::type_id::create("mon",this);
  endfunction

  function void connect_phase(uvm_phase phase);
    drv.seq_item_port.connect(sqr.seq_item_export);
  endfunction
endclass

////////////////////////////////////////////////////////////
// Environment
////////////////////////////////////////////////////////////
class fsm_env extends uvm_env;
  `uvm_component_utils(fsm_env)

  fsm_agent agent;
  fsm_scoreboard sb;

  function new(string name, uvm_component parent);
    super.new(name,parent);
  endfunction

  function void build_phase(uvm_phase phase);
    agent = fsm_agent::type_id::create("agent",this);
    sb    = fsm_scoreboard::type_id::create("sb",this);
  endfunction

  function void connect_phase(uvm_phase phase);
    agent.mon.ap.connect(sb.imp);
  endfunction
endclass

////////////////////////////////////////////////////////////
// Test
////////////////////////////////////////////////////////////
class fsm_test extends uvm_test;
  `uvm_component_utils(fsm_test)

  fsm_env env;

  function new(string name, uvm_component parent);
    super.new(name,parent);
  endfunction

  function void build_phase(uvm_phase phase);
    env = fsm_env::type_id::create("env",this);
  endfunction

  task run_phase(uvm_phase phase);
    fsm_sequence seq;
    phase.raise_objection(this);
    seq = fsm_sequence::type_id::create("seq");
    seq.start(env.agent.sqr);
    #200;
    phase.drop_objection(this);
  endtask
endclass

////////////////////////////////////////////////////////////
// Top
////////////////////////////////////////////////////////////
module top;
  logic clk=0;
  always #5 clk = ~clk;

  fsm_if vif(clk);

  fsm_101 dut(
    .clk(clk),
    .sres(vif.sres),
    .din(vif.din),
    .dout(vif.dout),
    .state(vif.state)
  );

  initial begin
    uvm_config_db#(virtual fsm_if)::set(null,"*","vif",vif);
    run_test("fsm_test");
  end
endmodule
