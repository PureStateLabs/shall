--  SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
--  SPDX-FileCopyrightText: 2026 Pure State Labs, Inc.

--  "If no <message> is received for <time>, the <system> shall ..."
--
--  Loss of communication, a stuck sensor, or a task that stopped checking in.

package Shall.Heartbeats with
  Pure,
  SPARK_Mode
is

   type Watch is private
   with Default_Initial_Condition => not Started (Watch);
   --  Starts out not started, and nothing is lost yet.

   function Started (W : Watch) return Boolean;
   --  False until the first Update. The silence is measured from that Update,
   --  so a link that never comes up is reported as lost too.

   function Last_Update (W : Watch) return Tick;

   function Silent_For (W : Watch) return Span;
   --  Ticks since the last message.

   function Is_Lost (W : Watch; Limit : Span) return Boolean is
     (Started (W) and then Silent_For (W) >= Limit);

   procedure Update (W : in out Watch; Received : Boolean; Now : Tick)
   with
     Global => null,
     Post   =>
       Started (W)
       and then Last_Update (W) = Now
       and then Silent_For (W) =
                  (if Received or else not Started (W'Old) then 0
                   else Plus (Silent_For (W'Old),
                              Elapsed (Last_Update (W'Old), Now)));
   --  Call this once per cycle, with Received true if a message came in since
   --  the last call.

private

   type Watch is record
      Running : Boolean := False;
      Last    : Tick := 0;
      Silent  : Span := 0;
   end record;

   function Started (W : Watch) return Boolean is (W.Running);

   function Last_Update (W : Watch) return Tick is (W.Last);

   function Silent_For (W : Watch) return Span is (W.Silent);

end Shall.Heartbeats;
