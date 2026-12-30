--  SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
--  SPDX-FileCopyrightText: 2026 Pure State Labs, Inc.

package body Shall.Holds with
  SPARK_Mode
is

   procedure Update (T : in out Timer; Condition : Boolean; Now : Tick) is
   begin
      if Condition and then T.Active then
         T.Held := Plus (T.Held, Elapsed (T.Last, Now));
      else
         T.Held := 0;
      end if;

      T.Active := Condition;
      T.Last := Now;
   end Update;

end Shall.Holds;
