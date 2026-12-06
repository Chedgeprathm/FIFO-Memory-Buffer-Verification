// ------------------------------------------------------------------------------------
// ------------------------------------------------------------------------------------
// FILE NAME : sync_fifo_Environment.sv
// ------------------------------------------------------------------------------------
// DESCRIPTION : In the environment the other testbench components are instantiated 
//               and connected
// ------------------------------------------------------------------------------------
// KEYWORDS : new, main
// ------------------------------------------------------------------------------------
// DEPENDENCIES: sync_fifo_Transaction.sv, sync_fifo_Generator.sv, sync_fifo_Driver.sv, 
//               sync_fifo_Monitor.sv, sync_fifo_Scoreboard.sv
// ------------------------------------------------------------------------------------
// PARAMETERS
//
// PARAM NAME : RANGE : DESCRIPTION                  : DEFAULT VALUES
// ------------------------------------------------------------------------------------
// DATA_WIDTH  :   /   : I/O number of bits          : 32
// FIFO_DEPTH  :   /   : Total word stored           : 32
// FWFT        : [1:0] : Use FWFT config or standard : 1
// TEST_NUMBER :   /   : Number of test performed    : 500
// DEBUG       : [1:0] : Enable debug messages       : 1
// ------------------------------------------------------------------------------------

`ifndef FIFO_ENVIRONMENT_SV   
  `define FIFO_ENVIRONMENT_SV 

`include "sync_fifo_Transaction.sv"
`include "sync_fifo_Generator.sv"
`include "sync_fifo_Driver.sv"
`include "sync_fifo_Monitor.sv"
`include "sync_fifo_Scoreboard.sv"
`include "sync_fifo_interface.sv"

class sync_fifo_Environment #(int DATA_WIDTH = 32, int FIFO_DEPTH = 32, int FWFT = 1, int TEST_NUMBER = 500, int DEBUG = 1);

  sync_fifo_Generator #(DATA_WIDTH, DEBUG) gen;
  sync_fifo_Driver #(DATA_WIDTH, FWFT, DEBUG) drv;
  sync_fifo_Monitor #(DATA_WIDTH, FWFT, DEBUG) mon;
  sync_fifo_Scoreboard #(DATA_WIDTH, FIFO_DEPTH, FWFT, DEBUG) scb;

  mailbox gen2drv_mbx;
  mailbox mon2scb_mbx;
  mailbox mon2gen_mbx;
    
  event drvDone_ev;

  virtual sync_fifo_interface #(DATA_WIDTH) fifo_vif;

//-------------//
// CONSTRUCTOR //
//-------------//

  function new(input virtual sync_fifo_interface fifo_vif);
    if (this.DATA_WIDTH != fifo_vif.DATA_WIDTH) begin 
      $display("[Environment] Error: interfaces parameters mismatch");
      $finish;
    end else begin 
      this.fifo_vif = fifo_vif;
    end
        
    gen2drv_mbx = new();
    mon2scb_mbx = new();
    mon2gen_mbx = new();

    gen = new(gen2drv_mbx, mon2gen_mbx, TEST_NUMBER);
    drv = new(fifo_vif, gen2drv_mbx, drvDone_ev);
    mon = new(fifo_vif, mon2scb_mbx, mon2gen_mbx, drvDone_ev);
    scb = new(mon2scb_mbx);
  endfunction : new
  
//--------//
//  MAIN  //
//--------//

  task main();

    // Run test
    fork
      gen.main();
      drv.main();
      mon.main();
      scb.main();
    join_any
      
    $display("[Testbench] Finished, %0d transactions, %0d errors", gen.pkt.trx_count, scb.total_errors);

    if (DEBUG) begin
      foreach (scb.error_time[i]) begin
        $display("Error %0d at time: %0dns", i, scb.error_time[i]);
      end
    end

    $finish;
  endtask : main

endclass : sync_fifo_Environment 

`endif  
