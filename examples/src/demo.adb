--  SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
--  SPDX-FileCopyrightText: 2026 Pure State Labs, Inc.

--  Runs the lift station through a storm, a pump failure and a lost sensor.

with Ada.Text_IO;
with Lift_Station;
with Shall;

procedure Demo is
   use Lift_Station;
   use type Shall.Tick;

   S     : Station;
   Now   : Shall.Tick := Shall.Tick'Last - 30_000;
   --  Starts 30 seconds before the clock wraps, on purpose.
   Level : Integer := 900;
   Prev  : Outputs := All_Stopped;
   Alarm : Boolean := False;

   procedure Say (Second : Natural; Text : String) is
   begin
      Ada.Text_IO.Put_Line
        ("t =" & Second'Image & " s, level" & Level'Image & " mm: " & Text);
   end Say;
begin
   for Second in 1 .. 400 loop
      declare
         Storm  : constant Boolean := Second in 100 .. 170;
         Sensor : constant Boolean := Second not in 300 .. 330;
         P1_Ok  : constant Boolean := Second not in 220 .. 260;
         Input  : constant Inputs :=
           (Level       => Level,
            New_Reading => Sensor,
            In_Service  => (P1 => P1_Ok, P2 => True),
            Acknowledge => Second = 345);
      begin
         Step (S, Input, Now);

         for P in Pump loop
            if Running (S) (P) /= Prev (P) then
               Say (Second,
                    P'Image & (if Running (S) (P) then " starts" else " stops"));
            end if;
         end loop;

         if Alarm_Is_On (S) /= Alarm then
            Alarm := Alarm_Is_On (S);
            Say (Second, (if Alarm then "ALARM on" else "alarm cleared"));
         end if;

         Prev := Running (S);
         Level := Level + (if Storm then 95 else 30);
         for P in Pump loop
            Level := Level - (if Prev (P) then 60 else 0);
         end loop;
         Level := Integer'Max (0, Integer'Min (Level, Millimetres'Last));
         Now := Now + 1_000;
      end;
   end loop;
end Demo;
