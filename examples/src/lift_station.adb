--  SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
--  SPDX-FileCopyrightText: 2026 Pure State Labs, Inc.

package body Lift_Station with
  SPARK_Mode
is

   procedure Step (S : in out Station; Input : Inputs; Now : Shall.Tick) is
      Next_Lead : Duty.Choice;
      Next_Lag  : Duty.Choice;
      Others_Ok : Duty.Availability := Input.In_Service;
   begin
      --  R6, R7
      Shall.Heartbeats.Update (S.Link, Input.New_Reading, Now);
      Shall.Alarms.Update
        (S.Alarm,
         Cause       => Readings_Lost (S),
         Acknowledge => Input.Acknowledge);

      --  R1, R2: "for 5 seconds"
      Shall.Holds.Update (S.At_Start, Input.Level >= Start_Level, Now);
      Shall.Holds.Update (S.At_High, Input.Level >= High_Level, Now);

      S.Commands := All_Stopped;

      if Readings_Lost (S) or else Input.Level <= Stop_Level then
         --  R3, R6
         S.Pumping := False;
         S.Boosting := False;

      else
         if High_Held (S) then
            S.Boosting := True;
         end if;

         if not S.Pumping and then (Start_Held (S) or else High_Held (S)) then
            --  R4: a new cycle begins, so the next pump leads. A level that
            --  is high is above the start level too.
            S.Pumping := True;
            Next_Lead := Duty.Next (S.Lead_Pump, Input.In_Service);
            if Next_Lead.Found then
               S.Lead_Pump := Next_Lead.Chosen;
            end if;

         elsif S.Pumping and then not Input.In_Service (S.Lead_Pump) then
            --  The lead dropped out in the middle of a cycle.
            Next_Lead := Duty.Next (S.Lead_Pump, Input.In_Service);
            if Next_Lead.Found then
               S.Lead_Pump := Next_Lead.Chosen;
            end if;
         end if;

         if S.Pumping then
            --  R1, R5
            S.Commands (S.Lead_Pump) := Input.In_Service (S.Lead_Pump);

            if S.Boosting then
               --  R2, R5
               Others_Ok (S.Lead_Pump) := False;
               Next_Lag := Duty.Next (S.Lead_Pump, Others_Ok);
               if Next_Lag.Found then
                  S.Commands (Next_Lag.Chosen) := True;
               end if;
            end if;
         end if;
      end if;
   end Step;

end Lift_Station;
