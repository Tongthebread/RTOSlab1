-- Part 3: a buffer task connects a producer and consumer through rendezvous.

with Ada.Calendar;
with Ada.Text_IO;
with Ada.Numerics.Discrete_Random;
use Ada.Calendar;
use Ada.Text_IO;


procedure comm1 is

    -- Restrict generated values to the range accepted by the buffer.
    subtype Item is Integer range 0 .. 20;
	package Random_Item is new Ada.Numerics.Discrete_Random (Item);
	use Random_Item;

    Message: constant String := "Process communication";
	task buffer is
            -- Callers wait until the buffer accepts their Put or Get request.
		entry Put (numi : in Item);
		entry Get (numo : out Item);
	end buffer;

	task producer is
		-- Runs independently; communication goes through the buffer task.
	end producer;

	task consumer is
		-- Runs independently; communication goes through the buffer task.
	end consumer;

	task body buffer is 
		Message: constant String := "buffer executing";
                -- Only this task accesses the ten-slot circular FIFO.
		B : array (0 .. 9) of Item;
		Count : Integer := 0; -- Distinguishes an empty buffer from a full one.
		In_Index : Integer := 0; -- Next slot to write.
		Out_Index : Integer := 0; -- Next slot to read.
	begin
		Put_Line(Message);
		loop
                -- Accept an eligible request; wait if no eligible call is queued.
		select
		    -- Accept writes only while there is free space.
		    when Count < 10 =>
			accept Put(numi : in Item) do
			B(In_Index) := numi;
			end Put;
			Count := Count + 1;
			In_Index := (In_Index + 1) mod 10; -- Wrap back to the first slot.

		or
		    -- Accept reads only while at least one item is available.
		    when Count > 0 =>
			accept Get (numo : out Item) do
			numo := B(Out_Index);
			end Get;
			Count := Count - 1;
			Out_Index := (Out_Index + 1) mod 10; -- Read items in FIFO order.

		end select;
		end loop;
	end buffer;

	task body producer is 
		Message: constant String := "producer executing";
		G : Generator;
		Num : Item;
	begin
		Put_Line(Message);
		Reset(G); -- Initialize the producer's random-number generator.
		loop
                -- Keep producing; Put waits when the buffer is full.
			Num := Random(G);
			buffer.Put (Num);
		end loop;
	end producer;

	task body consumer is 
		Message: constant String := "consumer executing";
			Sum : Integer := 0;
			Num : item;
	begin
		Put_Line(Message);
		Main_Cycle:
		loop 
                -- Consume values until their running total exceeds 100.
			buffer.Get (Num);
			Sum := Sum + Num;
			exit Main_Cycle when Sum > 100;
		end loop Main_Cycle; 

                -- Stop the endless tasks so the enclosing procedure can finish.
			abort buffer;
			abort producer; 
		Put_Line("Ending the consumer");

		exception
			  -- Report a Tasking_Error raised by a failed task rendezvous.
			  when TASKING_ERROR =>
				  Put_Line("Buffer finished before producer");
	end consumer;
begin
	Put_Line(Message);
end comm1;
