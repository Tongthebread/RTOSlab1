with Ada.Text_IO;    use Ada.Text_IO;
with Ada.Real_Time;  use Ada.Real_Time;
with System;

with Webots_API;   use Webots_API;

package body Tasks is
  -- Run the Part 1 warm-up while main and the sync task handle Webots I/O.
  task HelloworldTask is
    entry Start;
    pragma Priority (System.Priority'First + 1);
  end HelloworldTask;

  task body HelloworldTask is
    Next_Time : Time;

  begin
    -- Wait for the first simulator frame before printing sensor readings.
    accept Start;
    -- Matching positive wheel speeds make the e-puck drive straight.
    set_motor_speed (LeftMotor, 300);
    set_motor_speed (RightMotor, 300);
    Next_Time := Clock;

    while not simulation_stopped loop
      -- LS2 faces the ground at the center front of the e-puck.
      Put_Line ("LS2:" & Integer'Image (read_light_sensor (LS2)));

      -- Schedule from the previous release to keep a 100 ms period.
      Next_Time := Next_Time + Period_Display;
      delay until Next_Time;
    end loop;
  end HelloworldTask;

  -- Start the warm-up and keep the main task alive until Webots resets.
  procedure Background is begin
    -- Main calls Background after receiving the first Webots frame.
    HelloworldTask.Start;
    while not simulation_stopped loop
      delay 0.25;
    end loop;
  end Background;

end Tasks;
