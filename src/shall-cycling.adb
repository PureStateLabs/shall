--  SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
--  SPDX-FileCopyrightText: 2026 Pure State Labs, Inc.

package body Shall.Cycling with
  SPARK_Mode
is

   procedure Update
     (M : in out Machine; Want : Boolean; Min_On, Min_Off : Span; Now : Tick)
   is
      Change : constant Boolean := May_Change (M, Min_On, Min_Off, Now);
      Time   : constant Span :=
        (if M.Running then Plus (M.Same, Elapsed (M.Last, Now)) else 0);
   begin
      if Change and then Want /= M.On then
         M.On := Want;
         M.Same := 0;
      else
         M.Same := Time;
      end if;

      M.Running := True;
      M.Last := Now;
   end Update;

end Shall.Cycling;
