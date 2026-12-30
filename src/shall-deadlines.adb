--  SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
--  SPDX-FileCopyrightText: 2026 Pure State Labs, Inc.

package body Shall.Deadlines with
  SPARK_Mode
is

   procedure Update
     (M        : in out Monitor;
      Trigger  : Boolean;
      Response : Boolean;
      Limit    : Span;
      Now      : Tick)
   is
      Total : constant Span := Waited_By (M, Now);
   begin
      case M.Current is
         when Idle =>
            M.Elapsed := 0;
            if Trigger and then not Response then
               M.Current := Waiting;
            end if;

         when Waiting =>
            if Total > Limit then
               M.Current := Missed;
               M.Elapsed := Total;
            elsif Response then
               M.Current := Idle;
               M.Elapsed := 0;
            else
               M.Elapsed := Total;
            end if;

         when Missed =>
            null;
      end case;

      M.Last := Now;
   end Update;

   procedure Reset (M : in out Monitor) is
   begin
      M.Current := Idle;
      M.Elapsed := 0;
   end Reset;

end Shall.Deadlines;
