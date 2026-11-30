-- Part 2: monitor F3 with a watchdog and skip missed cycle boundaries.

with Ada.Calendar;
with Ada.Text_IO;
with Ada.Numerics.Float_Random;

use Ada.Calendar;
use Ada.Text_IO;
use Ada.Numerics.Float_Random;

procedure cyclic_wd is
    Message: constant String := "Cyclic scheduler with watchdog";
        -- Keep cycle deadlines anchored to the original start time.
        d: Duration := 1.0;
        s: Integer := 0; -- Cycle counter; F3 runs on even cycles.
	Start_Time: Time := Clock;
   Next_Time: Time := Start_Time;
        

	-- Report execution times relative to the scheduler start.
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
      G : Generator;
	begin
		Put(Message);
		Put_Line(Duration'Image(Clock - Start_Time));
      Reset(G);
      -- Randomly simulate work that exceeds the watchdog's half-second limit.
      if Random(G) > 0.5 then
      delay 1.0;
      end if;
	end f3;
	
	task Watchdog is
          -- Rendezvous mark the beginning and end of each F3 execution.
          entry Start_Timer;
          entry Stop_Timer; 	
	end Watchdog;

	task body Watchdog is
		begin
		loop
         accept Start_Timer; -- Arm the watchdog for one F3 execution.
         select
         -- Normal completion cancels the pending timeout.
         accept Stop_Timer;
         or
         delay 0.5;
         Put_Line("[Watchdog] Warning: F3 mised deadline!");
         -- After a timeout, wait for F3 to finish before accepting another start.
         accept Stop_Timer;
         end select; 
		end loop;
	end Watchdog;

	begin

        loop
            -- F1 and F2 run every cycle; F3 starts halfway into even cycles.
              f1;
              f2;
              if s mod 2 = 0 then
              delay until Next_Time + 0.5;
              -- Measure F3's execution independently in the watchdog task.
              Watchdog.Start_Timer;
              f3;
              Watchdog.Stop_Timer;
              end if;
              s := s + 1;
              Next_Time := Next_Time + d;
              -- Skip elapsed boundaries after an overrun to resume in the future.
              while Next_Time < Clock loop
               Next_Time := Next_Time + d;
              end loop;
              delay until Next_Time;       
        end loop;
end cyclic_wd;

