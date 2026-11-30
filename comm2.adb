-- Protected types: Ada lab part 4.
-- A producer and consumer share a bounded FIFO through a protected object.

with Ada.Calendar;
with Ada.Text_IO;
with Ada.Numerics.Discrete_Random;
use Ada.Calendar;
use Ada.Text_IO;

procedure comm2 is
    Message: constant String := "Protected Object";
    	type BufferArray is array (0 .. 9) of Integer;
      -- Restrict generated values to the range accepted by the buffer.
      subtype Item is Integer range  0 .. 20;
      package Random_Item is new Ada.Numerics.Discrete_Random(Item);
      use Random_Item;

	-- Protected entries serialize access to the shared buffer state.
	protected  buffer is
      entry Put (numi : in Item);
      entry Get (numo : out Item);

	private
      -- Count distinguishes an empty buffer from a full one when indices match.
      B : BufferArray;
      Count : Integer := 0;
      In_Index : Integer := 0;  -- Next slot to write.
      Out_Index : Integer := 0; -- Next slot to read.

	end buffer;

	task producer is
		-- Runs independently; no rendezvous entries are needed.
	end producer;

	task consumer is
		-- Runs independently; no rendezvous entries are needed.
	end consumer;

	protected body buffer is 

      -- Block producers while all ten slots are occupied.
      entry Put (numi : in Item) when Count < 10 is
      begin
            B (In_Index) := numi;
            Count := Count + 1;
            In_Index := (In_Index + 1) mod 10; -- Wrap around the circular buffer.
      end Put;

      -- Block consumers until an item is available.
      entry Get(numo : out Item) when Count > 0 is
      begin
            numo := B (Out_Index);
            Count := Count - 1;
            Out_Index := (Out_Index + 1) mod 10; -- Preserve FIFO order on wraparound.
      end Get;
	end buffer;

        task body producer is 
		Message: constant String := "producer executing";
      Num : Item;
      G : Generator;
	begin
		Put_Line(Message);
      Reset(G); -- Initialize the producer's random-number generator.
		loop
         -- Keep producing; Put waits automatically when the buffer is full.
         Num := Random(G);
         buffer.Put (Num);
		end loop;
	end producer;

	task body consumer is 
		Message: constant String := "consumer executing";
      Sum : Integer := 0;
      Num : Item;
	begin
		Put_Line(Message);
		Main_Cycle:
		loop 
         -- Consume values until their running total exceeds 100.
         buffer.Get (Num);
         Sum := Sum + Num;
         exit Main_Cycle when Sum > 100;

		end loop Main_Cycle; 

      -- Stop the endless producer so the enclosing procedure can finish.
      abort producer;
		Put_Line("Ending the consumer");
	end consumer;

begin
Put_Line(Message);
end comm2;
