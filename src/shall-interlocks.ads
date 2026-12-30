--  SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
--  SPDX-FileCopyrightText: 2026 Pure State Labs, Inc.

--  "Forward and reverse shall never be on together, and neither shall start
--  until both have been off for <time>."
--
--  Reversing contactors, up/down hoists, heat/cool changeover.

package Shall.Interlocks with
  Pure,
  SPARK_Mode
is

   type Side is (Off, Forward, Reverse_Side);
   --  One output with three values, so "both on" cannot even be written down.

   type Interlock is private
   with
     Default_Initial_Condition =>
       not Started (Interlock) and then Output (Interlock) = Off;
   --  Starts out Off. The dead time also applies after power-up, because
   --  nobody knows what the equipment was doing before.

   function Output (I : Interlock) return Side;

   function Started (I : Interlock) return Boolean;
   --  False until the first Update.

   function Last_Update (I : Interlock) return Tick;

   function Off_For (I : Interlock) return Span;
   --  How long the output has been Off, and 0 while a side is on.

   function Rested
     (I : Interlock; Dead_Time : Span; Now : Tick) return Boolean
   is
     (Started (I)
      and then Output (I) = Off
      and then Plus (Off_For (I), Elapsed (Last_Update (I), Now))
               >= Dead_Time);
   --  True if the dead time is over at Now.

   procedure Update
     (I : in out Interlock; Want : Side; Dead_Time : Span; Now : Tick)
   with
     Global => null,
     Post   =>
       Started (I)
       and then Last_Update (I) = Now

       --  It never goes straight from one side to the other.
       and then (if Output (I'Old) /= Off
                 then Output (I) in Off | Output (I'Old))

       --  It never runs a side nobody asked for.
       and then Output (I) in Off | Want

       --  It keeps running for as long as it is asked to.
       and then (if Output (I'Old) /= Off and then Want = Output (I'Old)
                 then Output (I) = Want)

       --  From Off, it starts exactly when the dead time is over.
       and then (if Output (I'Old) = Off and then Want /= Off
                 then (Output (I) = Want) = Rested (I'Old, Dead_Time, Now))

       --  The time off starts at 0 and counts every tick.
       and then Off_For (I) =
                  (if Output (I) = Off
                     and then Output (I'Old) = Off
                     and then Started (I'Old)
                   then Plus (Off_For (I'Old),
                              Elapsed (Last_Update (I'Old), Now))
                   else 0);
   --  Call this once per cycle, with a clock that never runs backwards. If it
   --  does, the dead time ends too early.

private

   type Interlock is record
      Current : Side := Off;
      Running : Boolean := False;
      Last    : Tick := 0;
      Resting : Span := 0;
   end record;

   function Output (I : Interlock) return Side is (I.Current);

   function Started (I : Interlock) return Boolean is (I.Running);

   function Last_Update (I : Interlock) return Tick is (I.Last);

   function Off_For (I : Interlock) return Span is (I.Resting);

end Shall.Interlocks;
