--  SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
--  SPDX-FileCopyrightText: 2026 Pure State Labs, Inc.

--  A two-pump lift station, written straight from its requirements.
--
--  R1  If the wet well is at or above the start level for 5 seconds, the
--      controller shall start the lead pump.
--  R2  If the wet well is at or above the high level for 5 seconds, the
--      controller shall start the lag pump as well.
--  R3  When the wet well is at or below the stop level, the controller shall
--      stop both pumps.
--  R4  The lead pump shall change after each pumping cycle.
--  R5  A pump that is out of service shall not run.
--  R6  If no level reading is received for 10 seconds, the controller shall
--      stop both pumps and raise the alarm.
--  R7  The alarm shall stay on until it has been acknowledged and the readings
--      are back.
--
--  The postcondition of Step says each of these in SPARK, one cycle at a
--  time, and GNATprove proves it.
--
--  This is an example, not a control system for a real site.

with Shall;
with Shall.Rotation;
private with Shall.Alarms;
private with Shall.Heartbeats;
private with Shall.Holds;

package Lift_Station with
  SPARK_Mode
is

   type Pump is (P1, P2);

   package Duty is new Shall.Rotation (Unit => Pump);

   subtype Millimetres is Integer range 0 .. 10_000;

   Stop_Level  : constant Millimetres := 500;
   Start_Level : constant Millimetres := 1_500;
   High_Level  : constant Millimetres := 2_500;

   --  One tick is one millisecond.
   Settling_Time : constant Shall.Span := 5_000;
   Longest_Gap   : constant Shall.Span := 10_000;

   type Inputs is record
      Level       : Millimetres;
      New_Reading : Boolean;
      In_Service  : Duty.Availability;
      Acknowledge : Boolean;
   end record;

   type Outputs is array (Pump) of Boolean;

   All_Stopped : constant Outputs := (others => False);

   type Station is private;

   function Running (S : Station) return Outputs;

   function Alarm_Is_On (S : Station) return Boolean;

   function Readings_Lost (S : Station) return Boolean;

   procedure Step (S : in out Station; Input : Inputs; Now : Shall.Tick)
   with
     Global => null,
     Post   =>
       --  R1
       (if Start_Held (S)
          and then not Readings_Lost (S)
          and then (for some P in Pump => Input.In_Service (P))
        then Running (S) (Lead (S)))

       --  R2
       and then (if High_Held (S) and then not Readings_Lost (S)
                 then (for all P in Pump =>
                         Running (S) (P) = Input.In_Service (P)))

       --  R3
       and then (if Input.Level <= Stop_Level then Running (S) = All_Stopped)

       --  R4
       and then (if Is_Pumping (S)
                   and then not Is_Pumping (S'Old)
                   and then (for some P in Pump => Input.In_Service (P))
                 then Duty.Is_Next (Lead (S'Old), Lead (S), Input.In_Service))

       --  R5
       and then (for all P in Pump =>
                   (if Running (S) (P) then Input.In_Service (P)))

       --  R6
       and then (if Readings_Lost (S)
                 then Running (S) = All_Stopped and then Alarm_Is_On (S))

       --  R7
       and then (if Alarm_Is_On (S'Old) and then not Input.Acknowledge
                 then Alarm_Is_On (S) or else Was_Acknowledged (S'Old));

   function Was_Acknowledged (S : Station) return Boolean;

   function Lead (S : Station) return Pump;
   --  The pump whose turn it is.

   function Is_Pumping (S : Station) return Boolean;
   --  True from the start of a pumping cycle until the next stop.

   function Start_Held (S : Station) return Boolean;
   --  The wet well has been at or above the start level for Settling_Time.

   function High_Held (S : Station) return Boolean;
   --  The same for the high level.

private

   type Station is record
      At_Start  : Shall.Holds.Timer;
      At_High   : Shall.Holds.Timer;
      Link      : Shall.Heartbeats.Watch;
      Alarm     : Shall.Alarms.Alarm;
      Pumping   : Boolean := False;
      Boosting  : Boolean := False;
      Lead_Pump : Pump := P2;
      Commands  : Outputs := (others => False);
   end record;

   function Running (S : Station) return Outputs is (S.Commands);

   function Alarm_Is_On (S : Station) return Boolean is
     (Shall.Alarms.Is_On (S.Alarm));

   function Was_Acknowledged (S : Station) return Boolean is
     (Shall.Alarms.Is_Acknowledged (S.Alarm));

   function Readings_Lost (S : Station) return Boolean is
     (Shall.Heartbeats.Is_Lost (S.Link, Longest_Gap));

   function Lead (S : Station) return Pump is (S.Lead_Pump);

   function Is_Pumping (S : Station) return Boolean is (S.Pumping);

   function Start_Held (S : Station) return Boolean is
     (Shall.Holds.Reached (S.At_Start, Settling_Time));

   function High_Held (S : Station) return Boolean is
     (Shall.Holds.Reached (S.At_High, Settling_Time));

end Lift_Station;
