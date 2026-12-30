--  SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
--  SPDX-FileCopyrightText: 2026 Pure State Labs, Inc.

--  "If <condition> for <time>, the <system> shall ..."
--
--  Use it to debounce a contact, ignore a brief spike, or wait until a level
--  has really been high for five seconds.

package Shall.Holds with
  Pure,
  SPARK_Mode
is

   type Timer is private
   with
     Default_Initial_Condition =>
       not Is_True (Timer) and then Held_For (Timer) = 0;
   --  Starts out with the condition false.

   function Is_True (T : Timer) return Boolean;
   --  The condition at the last Update.

   function Last_Update (T : Timer) return Tick;
   --  The clock reading at the last Update.

   function Held_For (T : Timer) return Span;
   --  How long the condition has been true without a break.

   function Reached (T : Timer; Limit : Span) return Boolean is
     (Is_True (T) and then Held_For (T) >= Limit);
   --  True once the condition has held for Limit ticks. It goes false again on
   --  the first Update where the condition is false.

   procedure Update (T : in out Timer; Condition : Boolean; Now : Tick)
   with
     Global => null,
     Post   =>
       Is_True (T) = Condition
       and then Last_Update (T) = Now
       and then Held_For (T) =
                  (if Condition and then Is_True (T'Old)
                   then Plus (Held_For (T'Old),
                              Elapsed (Last_Update (T'Old), Now))
                   else 0);
   --  Call this once per cycle.

private

   type Timer is record
      Active : Boolean := False;
      Last   : Tick := 0;
      Held   : Span := 0;
   end record;

   function Is_True (T : Timer) return Boolean is (T.Active);

   function Last_Update (T : Timer) return Tick is (T.Last);

   function Held_For (T : Timer) return Span is (T.Held);

end Shall.Holds;
