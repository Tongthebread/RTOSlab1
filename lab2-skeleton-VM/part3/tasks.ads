-- Part 3 follows the stripe and regulates speed around obstacles.
-- Background groups the sensing and control tasks for one simulation run.
package Tasks is
   -- Starts the periodic sensing, motor control, and display tasks
   -- after the first Webots frame arrives. Waits for them to finish.
   procedure Background;
end Tasks;
