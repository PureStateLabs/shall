--  SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
--  SPDX-FileCopyrightText: 2026 Pure State Labs, Inc.

package body Four_Rules with
  SPARK_Mode
is

   procedure Irradiator
     (Outage         : in out Shall.Holds.Timer;
      Power          : Boolean;
      Now            : Shall.Tick;
      Shield_Sources : out Boolean) is
   begin
      Shall.Holds.Update (Outage, Condition => not Power, Now => Now);
      Shield_Sources := Shall.Holds.Held_For (Outage) > 10_000;
   end Irradiator;

   procedure Garage_Door
     (Closing      : in out Shall.Deadlines.Monitor;
      Close        : Boolean;
      Closed_Limit : Boolean;
      Now          : Shall.Tick;
      Reverse_Door : out Boolean) is
   begin
      Shall.Deadlines.Update
        (Closing,
         Trigger  => Close,
         Response => Closed_Limit,
         Limit    => 30_000,
         Now      => Now);
      Reverse_Door :=
        Shall.Deadlines.State (Closing) = Shall.Deadlines.Missed;
   end Garage_Door;

   procedure Locomotive_Alerter
     (Alerter       : in out Shall.Heartbeats.Watch;
      Operator_Acts : Boolean;
      Cycle         : Timing_Cycle;
      Now           : Shall.Tick;
      Light         : out Boolean;
      Horn          : out Boolean) is
   begin
      Shall.Heartbeats.Update (Alerter, Received => Operator_Acts, Now => Now);
      Light := Shall.Heartbeats.Is_Lost (Alerter, Limit => Cycle - 5_000);
      Horn := Shall.Heartbeats.Is_Lost (Alerter, Limit => Cycle);
   end Locomotive_Alerter;

   procedure Ship_Alarm
     (Alarm       : in out Shall.Alarms.Alarm;
      Cause       : Boolean;
      Acknowledge : Boolean;
      Light       : out Boolean;
      Horn        : out Boolean) is
   begin
      Shall.Alarms.Update (Alarm, Cause, Acknowledge);
      Light := Shall.Alarms.Is_On (Alarm);
      Horn := Light and then not Shall.Alarms.Is_Acknowledged (Alarm);
   end Ship_Alarm;

end Four_Rules;
