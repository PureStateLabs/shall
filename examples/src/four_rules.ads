--  SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
--  SPDX-FileCopyrightText: 2026 Pure State Labs, Inc.

--  Four sentences from the U.S. Code of Federal Regulations, and what they look
--  like with this library. One tick is one millisecond.
--
--  They show what the packages are for. Using them does not mean that you meet
--  any of these rules.

with Shall;
with Shall.Alarms;
with Shall.Deadlines;
with Shall.Heartbeats;
with Shall.Holds;

package Four_Rules with
  SPARK_Mode
is

   use type Shall.Deadlines.Status;
   use type Shall.Tick;

   --  "If electrical power at a panoramic irradiator is lost for longer than 10
   --  seconds, the sources must automatically return to the shielded position."
   --  10 CFR 36.37(a)

   procedure Irradiator
     (Outage         : in out Shall.Holds.Timer;
      Power          : Boolean;
      Now            : Shall.Tick;
      Shield_Sources : out Boolean)
   with
     Global => null,
     Post   =>
       Shield_Sources =
         (not Power and then Shall.Holds.Held_For (Outage) > 10_000);

   --  "An operator, using an inherent entrapment protection system that does
   --  not measure or monitor the actual position of the door, shall initiate
   --  reversal of the door and shall open the door a minimum 2 inches (50.8 mm)
   --  when the closed position limit device is not actuated within 30 seconds
   --  or less following the initiation of the close cycle."
   --  16 CFR 1211.7(b)(8)(i)

   procedure Garage_Door
     (Closing      : in out Shall.Deadlines.Monitor;
      Close        : Boolean;
      Closed_Limit : Boolean;
      Now          : Shall.Tick;
      Reverse_Door : out Boolean)
   with
     Global => null,
     Post   =>
       --  While the door is closing, it is sent back exactly when more than 30
       --  seconds have gone by.
       (if Shall.Deadlines.State (Closing'Old) = Shall.Deadlines.Waiting
        then
          Reverse_Door =
            (Shall.Deadlines.Waited_By (Closing'Old, Now) > 30_000));

   --  "All alerters shall provide an audio alarm upon expiration of the timing
   --  cycle interval. An alerter on a locomotive that is placed in service for
   --  the first time on or after June 10, 2013, shall display a visual
   --  indication to the operator at least five seconds prior to an audio
   --  alarm."
   --  49 CFR 229.140(c)

   subtype Timing_Cycle is Shall.Span range 5_000 .. 130_000;

   procedure Locomotive_Alerter
     (Alerter       : in out Shall.Heartbeats.Watch;
      Operator_Acts : Boolean;
      Cycle         : Timing_Cycle;
      Now           : Shall.Tick;
      Light         : out Boolean;
      Horn          : out Boolean)
   with Global => null, Post => (if Horn then Light);

   --  "All alarms must ... (vi) Visually annunciate until the alarm is manually
   --  acknowledged and the alarm condition is cleared; (vii) Audibly annunciate
   --  until manually acknowledged; (viii) Not prevent annunciation of
   --  subsequent alarms because of previous alarm acknowledgement; and (ix)
   --  Automatically reset to the normal operating condition only after the
   --  alarm has been manually acknowledged and the alarm condition is cleared."
   --  46 CFR 62.25-20(e)(1)

   procedure Ship_Alarm
     (Alarm       : in out Shall.Alarms.Alarm;
      Cause       : Boolean;
      Acknowledge : Boolean;
      Light       : out Boolean;
      Horn        : out Boolean)
   with
     Global => null,
     Post   =>
       --  (vi) and (ix)
       (if Cause
          or else (Shall.Alarms.Is_On (Alarm'Old)
                   and then not Acknowledge
                   and then not Shall.Alarms.Is_Acknowledged (Alarm'Old))
        then Light)

       --  (viii)
       and then (if Cause and then not Shall.Alarms.Is_On (Alarm'Old)
                 then Horn);

end Four_Rules;
