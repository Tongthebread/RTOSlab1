pragma Locking_Policy (Ceiling_Locking);

with Ada.Real_Time; use Ada.Real_Time;
with Ada.Text_IO;   use Ada.Text_IO;
with System;
with Webots_API;    use Webots_API;

package body Tasks is
   Dispatcher_Priority : constant System.Priority := System.Priority'First + 1;
   Motor_Priority       : constant System.Priority := System.Priority'First + 2;
   Poll_Period          : constant Time_Span := Milliseconds (10);
   -- Give the Webots ground sensor one sampling period before using it.
   Ground_Sampling_Ms   : constant := 32;
   -- The arena gave approximately 842 on white and 298 on the stripe.
   Black_Line_Threshold : constant := 600;
   Drive_Speed          : constant := 200;

   type EventID is
     (UpPressed, UpReleased, DownPressed, DownReleased,
      LeftPressed, LeftReleased, RightPressed, RightReleased,
      BlackLineDetected, BlackLineCleared, SimulationEnded);

   type Key_State is array (ButtonID) of Boolean;
   No_Keys : constant Key_State := (others => False);

   Key_Event : constant array (ButtonID, Boolean) of EventID :=
     (UpButton    => (True => UpPressed,    False => UpReleased),
      DownButton  => (True => DownPressed,  False => DownReleased),
      LeftButton  => (True => LeftPressed,  False => LeftReleased),
      RightButton => (True => RightPressed, False => RightReleased));

   -- A poll can produce one line event and one event per arrow key.
   Max_Events : constant := 5;
   type Event_List is array (1 .. Max_Events) of EventID;
   type Event_Batch is record
      IDs   : Event_List := (others => SimulationEnded);
      Count : Natural range 0 .. Max_Events := 0;
   end record;

   -- Transfer an entire poll so a line hit and a key change are handled
   -- together before selecting any new motor speeds.
   protected Event is
      pragma Priority (Motor_Priority);
      entry Wait (Changes : out Event_Batch);
      procedure Signal (Changes : in Event_Batch; Accepted : out Boolean);
   private
      Pending   : Event_Batch;
      Signalled : Boolean := False;
   end Event;

   protected body Event is
      entry Wait (Changes : out Event_Batch) when Signalled is
      begin
         Changes := Pending;
         Signalled := False;
      end Wait;

      procedure Signal (Changes : in Event_Batch; Accepted : out Boolean) is
      begin
         Accepted := not Signalled;
         if Accepted then
            Pending := Changes;
            Signalled := True;
         end if;
      end Signal;
   end Event;

   procedure Background is
      task EventDispatcherTask is
         pragma Priority (Dispatcher_Priority);
      end EventDispatcherTask;

      task MotorControlTask is
         pragma Priority (Motor_Priority);
      end MotorControlTask;

      -- Only this task reads the inputs and produces transition events.
      task body EventDispatcherTask is
         Previous_Keys    : Key_State := No_Keys;
         Previous_On_Line : Boolean := True;
         Changes          : Event_Batch;

         procedure Add (ID : EventID) is
         begin
            Changes.Count := Changes.Count + 1;
            Changes.IDs (Changes.Count) := ID;
         end Add;

         procedure Send_Changes is
            Accepted : Boolean;
         begin
            -- Keep each transition even if the previous poll is still pending.
            loop
               Event.Signal (Changes, Accepted);
               exit when Accepted;
               delay 0.001;
            end loop;
         end Send_Changes;
      begin
         loop
            Changes.Count := 0;

            if simulation_stopped then
               Add (SimulationEnded);
               Send_Changes;
               exit;
            end if;

            declare
               Next_Poll : constant Time := Clock + Poll_Period;
               On_Line   : constant Boolean :=
                 simulation_time < Ground_Sampling_Ms
                 or else read_light_sensor (LS2) <= Black_Line_Threshold;
            begin
               if On_Line /= Previous_On_Line then
                  Add (if On_Line then BlackLineDetected else BlackLineCleared);
                  Previous_On_Line := On_Line;
               end if;

               for Key in ButtonID loop
                  declare
                     Held : constant Boolean := button_pressed (Key);
                  begin
                     if Held /= Previous_Keys (Key) then
                        Add (Key_Event (Key, Held));
                        Previous_Keys (Key) := Held;
                     end if;
                  end;
               end loop;

               if Changes.Count > 0 then
                  Send_Changes;
               end if;
               delay until Next_Poll;
            end;
         end loop;
      end EventDispatcherTask;

      -- Keep the driving state local and read changes through Event.Wait.
      task body MotorControlTask is
         Changes : Event_Batch;
         Held    : Key_State := No_Keys;
         On_Line : Boolean := True;
         Armed   : Boolean := False;
         Done    : Boolean := False;

         procedure Drive (Left_Speed, Right_Speed : Integer) is
         begin
            set_motor_speed (LeftMotor, Left_Speed);
            set_motor_speed (RightMotor, Right_Speed);
            for Index in 1 .. Changes.Count loop
               Put_Line (EventID'Image (Changes.IDs (Index)));
            end loop;
            Put_Line ("Wheels:" & Integer'Image (Left_Speed)
                      & " /" & Integer'Image (Right_Speed));
         end Drive;
      begin
         loop
            Event.Wait (Changes);
            for Index in 1 .. Changes.Count loop
               declare
                  ID : constant EventID := Changes.IDs (Index);
               begin
                  case ID is
                     when UpPressed | UpReleased =>
                        Held (UpButton) := ID = UpPressed;
                     when DownPressed | DownReleased =>
                        Held (DownButton) := ID = DownPressed;
                     when LeftPressed | LeftReleased =>
                        Held (LeftButton) := ID = LeftPressed;
                     when RightPressed | RightReleased =>
                        Held (RightButton) := ID = RightPressed;
                     when BlackLineDetected =>
                        On_Line := True;
                     when BlackLineCleared =>
                        On_Line := False;
                     when SimulationEnded =>
                        Done := True;
                  end case;
               end;
            end loop;

            -- After a line stop, release every arrow on clear ground to rearm.
            if On_Line then
               Armed := False;
            elsif Held = No_Keys then
               Armed := True;
            end if;

            if Done or else not Armed then
               Drive (0, 0);
            elsif Held = Key_State'(UpButton => True, others => False) then
               Drive (Drive_Speed, Drive_Speed);
            elsif Held = Key_State'(DownButton => True, others => False) then
               Drive (-Drive_Speed, -Drive_Speed);
            elsif Held = Key_State'(LeftButton => True, others => False) then
               Drive (-Drive_Speed, Drive_Speed);
            elsif Held = Key_State'(RightButton => True, others => False) then
               Drive (Drive_Speed, -Drive_Speed);
            else
               Drive (0, 0);
            end if;

            exit when Done;
         end loop;
      end MotorControlTask;
   begin
      -- Main has synchronized once before these tasks start.
      null;
   end Background;
end Tasks;
