--  SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
--  SPDX-FileCopyrightText: 2026 Pure State Labs, Inc.

--  "When <trigger>, the <system> shall <respond> within <time>."
--
--  Watches for the response and tells you if it was late or never came. A miss
--  is remembered until you call Reset, so a slow reader cannot overlook it.

package Shall.Deadlines with
  Pure,
  SPARK_Mode
is

   type Status is (Idle, Waiting, Missed);

   type Monitor is private
   with
     Default_Initial_Condition =>
       State (Monitor) = Idle and then Waited (Monitor) = 0;
   --  Starts out Idle.

   function State (M : Monitor) return Status;

   function Last_Update (M : Monitor) return Tick;

   function Waited (M : Monitor) return Span;
   --  Ticks since the trigger while Waiting, 0 when Idle, and how long it took
   --  to notice when Missed.

   function Waited_By (M : Monitor; Now : Tick) return Span is
     (Plus (Waited (M), Elapsed (Last_Update (M), Now)));
   --  Only means something while Waiting: what Waited will be at Now if there
   --  is no response by then.

   procedure Update
     (M        : in out Monitor;
      Trigger  : Boolean;
      Response : Boolean;
      Limit    : Span;
      Now      : Tick)
   with
     Global         => null,
     Post           => Last_Update (M) = Now,
     Contract_Cases =>
       (State (M) = Idle and then Trigger and then not Response =>
          State (M) = Waiting and then Waited (M) = 0,

        State (M) = Idle and then (Response or else not Trigger) =>
          State (M) = Idle and then Waited (M) = 0,

        State (M) = Waiting and then Waited_By (M, Now) > Limit =>
          State (M) = Missed and then Waited (M) = Waited_By (M'Old, Now),

        State (M) = Waiting
        and then Waited_By (M, Now) <= Limit
        and then Response =>
          State (M) = Idle and then Waited (M) = 0,

        State (M) = Waiting
        and then Waited_By (M, Now) <= Limit
        and then not Response =>
          State (M) = Waiting and then Waited (M) = Waited_By (M'Old, Now),

        State (M) = Missed =>
          State (M) = Missed and then Waited (M) = Waited (M'Old));
   --  Call this once per cycle. A response that arrives after the limit still
   --  counts as Missed. A second trigger while Waiting does not restart the
   --  time.

   procedure Reset (M : in out Monitor)
   with Global => null, Post => State (M) = Idle and then Waited (M) = 0;
   --  Clears a miss and gets ready for the next trigger.

private

   type Monitor is record
      Current : Status := Idle;
      Last    : Tick := 0;
      Elapsed : Span := 0;
   end record;

   function State (M : Monitor) return Status is (M.Current);

   function Last_Update (M : Monitor) return Tick is (M.Last);

   function Waited (M : Monitor) return Span is (M.Elapsed);

end Shall.Deadlines;
