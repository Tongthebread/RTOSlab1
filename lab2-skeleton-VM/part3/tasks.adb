pragma Locking_Policy (Ceiling_Locking);

with Ada.Real_Time; use Ada.Real_Time;
with Ada.Text_IO;   use Ada.Text_IO;
with System;
with Webots_API;    use Webots_API;

package body Tasks is
   Display_Priority  : constant System.Priority := System.Priority'First + 1;
   Sensor_Priority   : constant System.Priority := System.Priority'First + 2;
   Motor_Priority    : constant System.Priority := System.Priority'First + 3;
   Line_Period       : constant Time_Span := Milliseconds (10);
   Distance_Period   : constant Time_Span := Milliseconds (20);
   Motor_Period      : constant Time_Span := Milliseconds (5);
   Display_Period    : constant Time_Span := Milliseconds (250);

   Sensor_Warmup_Ms  : constant := 32;  -- Sampling period in the C controller.
   Line_Cutoff       : constant := 750; -- About 840 on white and 300 on black.
   Cruise_Speed      : constant := 240;
   Max_Steering      : constant := 225;
   Search_Speed      : constant := 115;

   -- The supplied API exposes the front-right IR sensor (ps0). Its
   -- reading increases as an obstacle gets closer.
   Clear_Reading     : constant := 85;
   Stop_Reading      : constant := 245;
   Resume_Reading    : constant := 230;
   subtype Percent is Integer range 0 .. 100;

   type Ground_Readings is array (LightSensorID) of Integer;
   type Line_Command is record
      Ground : Ground_Readings := (others => 0);
      Found  : Boolean := False;
      Left   : Integer := 0;
      Right  : Integer := 0;
   end record;

   type Distance_Command is record
      Reading : Integer := 0;
      Limit   : Percent := 0;
   end record;

   type Drive_Data is record
      Line     : Line_Command;
      Distance : Distance_Command;
   end record;

   -- Each producer owns one command. The motor and display tasks read both
   -- commands in a single protected call. Both start at zero speed.
   protected Drive_State is
      pragma Priority (Motor_Priority);
      procedure Set_Line (Command : Line_Command);
      procedure Set_Distance (Command : Distance_Command);
      function Get return Drive_Data;
   private
      Data : Drive_Data;
   end Drive_State;

   protected body Drive_State is
      procedure Set_Line (Command : Line_Command) is
      begin
         Data.Line := Command;
      end Set_Line;

      procedure Set_Distance (Command : Distance_Command) is
      begin
         Data.Distance := Command;
      end Set_Distance;

      function Get return Drive_Data is
      begin
         return Data;
      end Get;
   end Drive_State;

   procedure Wait_For_Next (Release : in out Time; Period : Time_Span) is
      Now : constant Time := Clock;
   begin
      -- Use absolute releases to avoid drift and skip catch-up runs.
      Release := Release + Period;
      if Release <= Now then
         Release := Now + Period;
      end if;
      delay until Release;
   end Wait_For_Next;

   procedure Background is
      task LineFollowingTask is
         pragma Priority (Sensor_Priority);
      end LineFollowingTask;

      task DistanceTask is
         pragma Priority (Sensor_Priority);
      end DistanceTask;

      task MotorControlTask is
         pragma Priority (Motor_Priority);
      end MotorControlTask;

      task DisplayTask is
         pragma Priority (Display_Priority);
      end DisplayTask;

      task body LineFollowingTask is
         Release   : Time := Clock;
         Last_Turn : Integer range -1 .. 1 := 1;
         Command   : Line_Command;
         Darkness  : Ground_Readings;
         Total     : Integer;
         Steering  : Integer;
         Forward   : Integer;
      begin
         while not simulation_stopped loop
            if simulation_time >= Sensor_Warmup_Ms then
               for Sensor in LightSensorID loop
                  Command.Ground (Sensor) := read_light_sensor (Sensor);
                  Darkness (Sensor) :=
                    Integer'Max (0, Line_Cutoff - Command.Ground (Sensor));
               end loop;
               Total := Darkness (LS1) + Darkness (LS2) + Darkness (LS3);
               Command.Found := Total > 0;

               if Command.Found then
                  -- The weighted line position ranges from left to right.
                  -- Turn toward it and reduce forward speed on sharp bends.
                  Steering :=
                    Max_Steering * (Darkness (LS3) - Darkness (LS1)) / Total;
                  Forward := Cruise_Speed - abs Steering / 3;
                  Command.Left := Integer'Max (0, Forward + Steering);
                  Command.Right := Integer'Max (0, Forward - Steering);

                  -- Ignore small asymmetries when remembering a search side.
                  if abs Steering >= 20 then
                     Last_Turn := (if Steering > 0 then 1 else -1);
                  end if;
               else
                  -- Search in place toward the last side that saw the line.
                  Command.Left := Last_Turn * Search_Speed;
                  Command.Right := -Command.Left;
               end if;

               Drive_State.Set_Line (Command);
            end if;
            Wait_For_Next (Release, Line_Period);
         end loop;
      end LineFollowingTask;

      task body DistanceTask is
         Release  : Time := Clock;
         Command  : Distance_Command;
         Filtered : Integer := Clear_Reading;
         Holding  : Boolean := False;
      begin
         while not simulation_stopped loop
            if simulation_time >= Sensor_Warmup_Ms then
               Command.Reading := read_distance_sensor;

               -- Respond immediately to an approaching box and smooth the
               -- speed increase as it moves away or the IR reading fluctuates.
               Filtered := Integer'Max
                 (Command.Reading, (Filtered + Command.Reading) / 2);
               -- Keep stopped through sensor noise until the box opens a gap.
               Holding := Filtered >= Stop_Reading
                 or else (Holding and then Filtered > Resume_Reading);
               -- Ramp from full cruise at Clear_Reading to zero at Stop_Reading.
               Command.Limit :=
                 (if Holding then 0
                  else Integer'Min (100, 100 * (Stop_Reading - Filtered)
                                    / (Stop_Reading - Clear_Reading)));
               Drive_State.Set_Distance (Command);
            end if;
            Wait_For_Next (Release, Distance_Period);
         end loop;
      end DistanceTask;

      task body MotorControlTask is
         Release : Time := Clock;
         State   : Drive_Data;
      begin
         while not simulation_stopped loop
            State := Drive_State.Get;
            -- Scale both wheels equally to preserve the requested turn.
            set_motor_speed (LeftMotor, State.Line.Left * State.Distance.Limit / 100);
            set_motor_speed (RightMotor, State.Line.Right * State.Distance.Limit / 100);
            Wait_For_Next (Release, Motor_Period);
         end loop;
         set_motor_speed (LeftMotor, 0);
         set_motor_speed (RightMotor, 0);
      end MotorControlTask;

      task body DisplayTask is
         Release : Time := Clock;
         State   : Drive_Data;
      begin
         while not simulation_stopped loop
            State := Drive_State.Get;
            Put_Line
              ((if State.Line.Found then "Tracking" else "Searching")
               & " | LS1/LS2/LS3:"
               & Integer'Image (State.Line.Ground (LS1))
               & Integer'Image (State.Line.Ground (LS2))
               & Integer'Image (State.Line.Ground (LS3))
               & " | Front IR:" & Integer'Image (State.Distance.Reading)
               & " | Speed limit:" & Percent'Image (State.Distance.Limit) & "%");
            Wait_For_Next (Release, Display_Period);
         end loop;
      end DisplayTask;
   begin
      -- The tasks activate together here and finish when Webots resets.
      null;
   end Background;
end Tasks;
