-- Part 2 handles manual driving and the black-line stop.
-- The main procedure calls Background to start the two application tasks.
package Tasks is
   -- Starts the dispatcher and motor task after the first Webots frame.
   -- Both tasks finish before Background returns.
   procedure Background;
end Tasks;
