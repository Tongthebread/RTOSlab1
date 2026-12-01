# Running Parts 2 and 3 in Webots

Both parts use Webots R2020b and the same e-puck world. Part 2 uses the arrow keys. Part 3 drives automatically.

## Open the lab world

1. Open **Finder → Applications → Webots**.
2. In Webots, choose **File → Open World** and open [e-puck_line.wbt](e-puck/worlds/e-puck_line.wbt). The project folder is `~/Documents/GitHub/RTOSlab1/lab2-skeleton-VM`.
3. Keep the simulation paused while you position the robot. Use **Shift + left-click drag** to move it.

The e-puck controller is already built on this Mac. If Webots reports that the controller is missing or cannot start, rebuild it in macOS Terminal:

```bash
cd ~/Documents/GitHub/RTOSlab1/lab2-skeleton-VM/e-puck/controllers/e-puck_line
/usr/bin/make -B WEBOTS_HOME=/Applications/Webots.app CC='/usr/bin/clang -arch x86_64'
```

## Part 2 Keyboard control

1. Place the robot on the white floor inside the black loop. Then choose **Simulation → Real-time**.
2. In macOS Terminal, run:

   ```bash
   cd ~/Documents/GitHub/RTOSlab1/lab2-skeleton-VM/part2
   export PATH="$HOME/.local/share/alire/toolchains/gnat_native_16.2.0_832e08ad/bin:$PATH"
   gnatmake main.adb && ./main
   ```

3. Click inside the Webots arena and hold one arrow at a time. **↑** drives forward, **↓** drives backward, and **←** and **→** turn the robot in place.
4. Drive toward the black line. The wheels should stop even while you hold an arrow. To drive again, place the robot back on the white floor, release all arrows, and press one again. Check Terminal for `BLACKLINEDETECTED` and `Wheels: 0 / 0`.

## Switch between parts

In Webots, click **Pause** first. Then press **Ctrl+C** in the Terminal running Ada. Click **Reset Simulation** in Webots before positioning the robot for the next run. Use the same sequence after finishing Part 3.

## Part 3 Automatic line following

1. With Webots paused, place the robot over the black stripe with its front pointing along the stripe. It can start facing either direction. Then choose **Simulation → Real-time**.
2. In macOS Terminal, run:

   ```bash
   cd ~/Documents/GitHub/RTOSlab1/lab2-skeleton-VM/part3
   export PATH="$HOME/.local/share/alire/toolchains/gnat_native_16.2.0_832e08ad/bin:$PATH"
   gnatmake main.adb && ./main
   ```

3. Watch the robot follow the line. To test distance control, place a box ahead on the stripe. The robot should slow as it approaches and stop short of the box. Move the box forward slowly to see the robot follow it. Terminal shows `Tracking` or `Searching`, the three ground sensor readings, the front distance reading, and the speed limit.

## If Ada cannot connect

Webots and Ada connect locally on TCP port `10020`. The Webots controller accepts one Ada connection per simulation run. After stopping one part, click **Reset Simulation**, start **Real-time**, and then run the other part.

If Terminal shows `raised TASKING_ERROR` immediately after `./main` starts, the Ada startup task may have failed to connect. Run `lsof -nP -iTCP:10020 -sTCP:LISTEN` in macOS Terminal to check for a listening controller. If the command prints nothing after restarting the simulation, use **File → Open World** to reopen the [lab world](e-puck/worlds/e-puck_line.wbt) from the project folder. Start **Real-time** and check the Webots console for controller errors before retrying.
