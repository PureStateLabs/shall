--  SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
--  SPDX-FileCopyrightText: 2026 Pure State Labs, Inc.

--  "Once stopped, the <machine> shall not restart for <time>, and once
--  started, it shall run for at least <time>."
--
--  Compressors, burners and motors that wear out when they start too often.

package Shall.Cycling with
  Pure,
  SPARK_Mode
is

   type Machine is private
   with
     Default_Initial_Condition =>
       not Started (Machine) and then not Is_Running (Machine);
   --  Starts out stopped. The off time also applies after power-up, because
   --  nobody knows when the machine last ran.

   function Is_Running (M : Machine) return Boolean;

   function Started (M : Machine) return Boolean;
   --  False until the first Update.

   function Last_Update (M : Machine) return Tick;

   function Unchanged_For (M : Machine) return Span;
   --  How long it has been running, or stopped, without a change.

   function May_Change
     (M : Machine; Min_On, Min_Off : Span; Now : Tick) return Boolean
   is
     (Started (M)
      and then Plus (Unchanged_For (M), Elapsed (Last_Update (M), Now))
               >= (if Is_Running (M) then Min_On else Min_Off));
   --  True if the minimum run time, or the minimum off time, is over at Now.

   procedure Update
     (M : in out Machine; Want : Boolean; Min_On, Min_Off : Span; Now : Tick)
   with
     Global => null,
     Post   =>
       Started (M)
       and then Last_Update (M) = Now

       --  It does what it is asked to as soon as the time is up, and not
       --  before.
       and then Is_Running (M) =
                  (if May_Change (M'Old, Min_On, Min_Off, Now) then Want
                   else Is_Running (M'Old))

       --  The time starts at 0 on a change and counts every tick.
       and then Unchanged_For (M) =
                  (if Started (M'Old)
                     and then Is_Running (M) = Is_Running (M'Old)
                   then Plus (Unchanged_For (M'Old),
                              Elapsed (Last_Update (M'Old), Now))
                   else 0);
   --  Call this once per cycle, with Want true while the machine should run.
   --  A fault has to stop it at once, so pass Min_On => 0 on that call. The
   --  off time still has to pass before the next start.

private

   type Machine is record
      Running : Boolean := False;
      On      : Boolean := False;
      Last    : Tick := 0;
      Same    : Span := 0;
   end record;

   function Is_Running (M : Machine) return Boolean is (M.On);

   function Started (M : Machine) return Boolean is (M.Running);

   function Last_Update (M : Machine) return Tick is (M.Last);

   function Unchanged_For (M : Machine) return Span is (M.Same);

end Shall.Cycling;
