// ------------------------------------------------------------------------------------
// ------------------------------------------------------------------------------------
// FILE NAME : sync_fifo_Driver.sv
// ------------------------------------------------------------------------------------
// DESCRIPTION : The driver drives the transaction into the DUT with the correct timing
// ------------------------------------------------------------------------------------
// KEYWORDS : new, reset, main
// ------------------------------------------------------------------------------------
// DEPENDENCIES: sync_fifo_Transaction.sv
// ------------------------------------------------------------------------------------
// PARAMETERS:
// 
// PARAM NAME : RANGE : DESCRIPTION                 : DEFAULT VALUE
// ------------------------------------------------------------------------------------
// DATA_WIDTH :   /   : I/O number of bits          : 32
// FWFT       : [1:0] : Use FWFT config or standard : 1
// DEBUG      : [1:0] : Enable debug messages       : 1
// ------------------------------------------------------------------------------------

`ifndef FIFO_DRIVER_SV
  `define FIFO_DRIVER_SV

`include "sync_fifo_Transaction.sv"

class sync_fifo_Driver #(int DATA_WIDTH = 32, int FWFT = 1, int DEBUG = 1);

  virtual sync_fifo_interface fifo_vif;

  mailbox gen2drv_mbx;

  event drvDone_ev;

  sync_fifo_Trx #(DATA_WIDTH) pkt;

//-------------//
// CONSTRUCTOR //
//-------------//

  // Connect interface and mailbox
  function new(input virtual sync_fifo_interface fifo_vif, input mailbox gen2drv_mbx, input event drvDone_ev);
    if (this.DATA_WIDTH != fifo_vif.DATA_WIDTH) begin 
      $display("[Driver] Error: interfaces parameters mismatch!");
      $finish;
    end else if (gen2drv_mbx == null) begin 
      $display("[Driver] Error: mailbox Generator -> Driver not connected!");
      $finish; 
    end else if (drvDone_ev == null) begin 
      $display("[Driver] Error: driver done event didn't connect");
      $finish;
    end else begin
      this.fifo_vif = fifo_vif;
      this.gen2drv_mbx = gen2drv_mbx;
      this.drvDone_ev = drvDone_ev;

      pkt = new(0);
    end     
  endfunction : new

//--------//
//  MAIN  //
//--------//

  // Drive transaction
  task main();
    $display("[Driver] [%0dns] Starting...", $time);   
      
    forever begin 
      $display("[Driver] [%0dns] Waiting transaction...", $time);  

      // Receive the transaction from the generator
      gen2drv_mbx.get(pkt);
      $display("[Driver] [%0dns] Transaction number %0d acquired!", $time, pkt.trx_id);

      // Pass the transaction to the DUT
      fifo_vif.write_i <= pkt.write_i;
      fifo_vif.read_i <= pkt.read_i;
      fifo_vif.wr_data_i <= pkt.wr_data_i;

      if (DEBUG) begin
        pkt.printInputs("Driver");
      end

      if (pkt.read_i && pkt.write_i) begin 
        $display("[Driver] [%0dns] Writing data...", $time);
        $display("[Driver] [%0dns] Reading data...", $time);
      end else if (pkt.write_i) begin 
        $display("[Driver] [%0dns] Writing data...", $time);
      end else if (pkt.read_i) begin 
        $display("[Driver] [%0dns] Reading data...", $time);  
      end else begin 
        $display("[Driver] [%0dns] No operation!", $time);
      end

      @(posedge fifo_vif.clk_i);  
      -> drvDone_ev;
    end 

    $display("[Driver] [%0dns] Finish!", $time);
  endtask : main

endclass : sync_fifo_Driver

`endif 
