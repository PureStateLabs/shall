--  SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
--  SPDX-FileCopyrightText: 2026 Pure State Labs, Inc.

--  "The alarm shall stay on until the operator has acknowledged it and the
--  cause has gone."
--
--  A brief fault cannot disappear before somebody has seen it.

package Shall.Alarms with
  Pure,
  SPARK_Mode
is

   type Alarm is private
   with Default_Initial_Condition => not Is_On (Alarm);
   --  Starts out off.

   function Is_On (A : Alarm) return Boolean;

   function Is_Acknowledged (A : Alarm) return Boolean
   with Post => (if Is_Acknowledged'Result then Is_On (A));
   --  True if the operator has acknowledged the alarm that is on now.

   procedure Update (A : in out Alarm; Cause, Acknowledge : Boolean)
   with
     Global => null,
     Post   =>
       --  A cause always turns it on.
       (if Cause then Is_On (A))

       --  It never turns itself on without one.
       and then (if not Cause and then not Is_On (A'Old) then not Is_On (A))

       --  With the cause gone, it goes off exactly when somebody has
       --  acknowledged it, now or earlier.
       and then (if not Cause and then Is_On (A'Old)
                 then Is_On (A) =
                        not (Acknowledge or else Is_Acknowledged (A'Old)))

       --  Only an alarm that was already on can be acknowledged, so holding
       --  the button down does not silence the next alarm in advance.
       and then Is_Acknowledged (A) =
                  (Cause
                   and then Is_On (A'Old)
                   and then (Acknowledge or else Is_Acknowledged (A'Old)));
   --  Call this once per cycle.

private

   type Status is (Off, Unseen, Seen);

   type Alarm is record
      Current : Status := Off;
   end record;

   function Is_On (A : Alarm) return Boolean is (A.Current /= Off);

   function Is_Acknowledged (A : Alarm) return Boolean is (A.Current = Seen);

end Shall.Alarms;
