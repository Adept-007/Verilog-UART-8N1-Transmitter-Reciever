`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 07.12.2026 11:39:39
// Design Name: 
// Module Name: testbench
// Project Name: 
// Target Devices: 
// Tool Versions: 
// Description: 
// 
// Dependencies: 
// 
// Revision:
// Revision 0.01 - File Created
// Additional Comments:
// 
//////////////////////////////////////////////////////////////////////////////////


module testbench();
localparam CLK_PERIOD=37;
reg clk=0;
reg rst_n=1;
reg [7:0]tx_data=0;
reg tx_data_valid=0;
wire tx_data_ready;
wire byteReady;
wire [7:0] rxByte;


//Expected byte queue and scoreboard counters
reg [7:0] tb_mem [0:15];
integer wr_ptr;
integer rd_ptr;
integer pass_count;
integer fail_count;
integer i;  

reg  [7:0] burst_bytes [0:3];

uart_top dut( .clk(clk),
              .rst_n(rst_n),
              .tx_data(tx_data),
              .tx_data_valid(tx_data_valid),
              .tx_data_ready(tx_data_ready),
              .byteReady(byteReady),
              .rxByte(rxByte)
              );
              
 always #(CLK_PERIOD/2) clk=~clk;
 
 //RX Scoreboard monitor
 always @(posedge clk) begin
        if(rst_n && byteReady==1'b1) begin
            if(rd_ptr >= wr_ptr) begin
                $display("[FAIL] %0t ns: Unexpected Byte Recieved: 0x%h",$time,rxByte);
                fail_count=fail_count+1;
                end
               
            else if(rxByte==tb_mem[rd_ptr]) begin
                $display("[PASS] %0t ns:  Byte #%0d matched->0x%h",$time,rd_ptr,rxByte);
                pass_count=pass_count+1;
                rd_ptr=rd_ptr+1;
                end
             else begin
           $display("[FAIL] %0t ns:  Byte #%0d mismatch-> expected 0x%h, got 0x%h",$time,rd_ptr,tb_mem[rd_ptr],rxByte);
                fail_count=fail_count+1;
                rd_ptr=rd_ptr+1;
                end
            end
   end   
   
   task send_single_byte;
   input [7:0] data;
   begin
        @(posedge clk) ;
          tx_data    <=data;
          tx_data_valid <=1'b1;
          tb_mem[wr_ptr] =data;
          wr_ptr = wr_ptr+1;
          
         @(posedge clk);
while (tx_data_ready !== 1'b1) @(posedge clk);
          tx_data_valid<=1'b0;
          
          wait(rd_ptr==wr_ptr);
          repeat(50) @(posedge clk);
          
          end
 endtask
 
 initial begin
        $dumpfile("uart_top_tb.vcd");
        $dumpvars(0,testbench);
        
        rst_n=1'b0;
        tx_data=8'd0;
        tx_data_valid=1'b0;
        wr_ptr=0;
        rd_ptr=0;
        pass_count=0;
        fail_count=0;
        burst_bytes[0] = 8'h12;
        burst_bytes[1] = 8'h34;
        burst_bytes[2] = 8'h56;
        burst_bytes[3] = 8'h78;
        
        //Test 1: Reset check and valid asserted immediately after reset
        repeat(5) @(posedge clk);
            if(tx_data_ready!=1'b0) begin
                    $display("[FAIL] %0t ns: tx_data_ready should be 0 during reset , got %b",$time,tx_data_ready);
                    fail_count=fail_count+1;
                    end
                    
             else begin
             $display("[PASS] %0t ns: tx_data_ready is 0 during reset , got %b",$time,tx_data_ready);
             end
             
        //Release Reset and immediately send 8'h55
        rst_n <=1'b1;
        tx_data<=8'h55;
        tx_data_valid<=1'b1;
        tb_mem[wr_ptr]=8'h55;
        wr_ptr=wr_ptr+1;
        
       @(posedge clk);
while (tx_data_ready !== 1'b1) @(posedge clk);
        tx_data_valid <=1'b0;
        
        wait(rd_ptr==wr_ptr);
        repeat (50) @(posedge clk);
        
      //Test 2: Single Byte Transfers
      send_single_byte(8'h53);
      send_single_byte(8'h00);
      send_single_byte(8'hFF);
      send_single_byte(8'hA5);
      
     //Test 3: back to back burst test
     @(posedge clk);
     for(i=0;i<4;i=i+1) begin
            tx_data<=burst_bytes[i];
            tx_data_valid<=1'b1;
            tb_mem[wr_ptr]=burst_bytes[i];
            wr_ptr=wr_ptr+1;
            
           @(posedge clk);
while (tx_data_ready !== 1'b1) @(posedge clk);
            end
            tx_data_valid<=1'b0;
            
            wait(rd_ptr==wr_ptr);
            repeat(500) @(posedge clk);
            
            $display("=======================================");
            if(fail_count==0 && pass_count==wr_ptr) begin
            $display("ALL TESTS PASSED (%0d/%0d bytes verified)",pass_count,wr_ptr);
            end
            else begin
            $display("TEST FAILED %0d passed , %0d failed (expected %0d bytes)",pass_count,fail_count,wr_ptr);
            end
            $display("=======================================");
            $finish;
            end
                 
endmodule
