--  SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
--  SPDX-FileCopyrightText: 2026 Pure State Labs, Inc.

package body Shall.Interlocks with
  SPARK_Mode
is

   procedure Update
     (I : in out Interlock; Want : Side; Dead_Time : Span; Now : Tick)
   is
      Was_Off : constant Boolean := I.Running and then I.Current = Off;
      Rest    : constant Span :=
        (if Was_Off then Plus (I.Resting, Elapsed (I.Last, Now)) else 0);
   begin
      if I.Current = Off then
         if Was_Off and then Rest >= Dead_Time then
            I.Current := Want;
         end if;

      elsif Want /= I.Current then
         I.Current := Off;
      end if;

      I.Resting := (if I.Current = Off then Rest else 0);
      I.Running := True;
      I.Last := Now;
   end Update;

end Shall.Interlocks;
