-- Part 1: run F1 and F2 every second, and F3 every other cycle.
with Ada.Calendar;
with Ada.Text_IO;
use Ada.Calendar;
use Ada.Text_IO;

procedure cyclic is
    Message: constant String := "Cyclic scheduler";
        -- Anchor cycle deadlines to the start time to avoid accumulating drift.
        d: Duration := 1.0;
	Start_Time: Time := Clock;
   Next_Time: Time := Start_Time;
	s: Integer := 0; -- Cycle counter; even cycles also run F3.
        

	-- Report each function's execution time relative to the scheduler start.
	procedure f1 is 
		Message: constant String := "f1 executing, time is now";
	begin
		Put(Message);
		Put_Line(Duration'Image(Clock - Start_Time));
	end f1;

	procedure f2 is 
		Message: constant String := "f2 executing, time is now";
	begin
		Put(Message);
		Put_Line(Duration'Image(Clock - Start_Time));
	end f2;

	procedure f3 is 
		Message: constant String := "f3 executing, time is now";
	begin
		Put(Message);
		Put_Line(Duration'Image(Clock - Start_Time));
	end f3;

	begin
        loop
            -- F1 and F2 run at the beginning of every cycle.
                f1;
                f2;
                if s mod 2 = 0 then
                -- Release F3 half a second into every other cycle.
                delay until Next_Time + 0.5;
                f3;
                end if;
                s := s + 1;
                -- Wait for the next absolute one-second cycle boundary.
                Next_Time := Next_Time + d;
                delay until Next_Time;
        end loop;
end cyclic;

