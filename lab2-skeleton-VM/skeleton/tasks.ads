with Ada.Real_Time; use Ada.Real_Time;

package Tasks is
  -- Starts the warm-up after the first Webots frame arrives.
  procedure Background;
private
  -- The warm-up prints ten readings per second of Ada clock time.
  Period_Display : constant Time_Span := Milliseconds (100);
end Tasks;
