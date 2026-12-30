--  SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
--  SPDX-FileCopyrightText: 2026 Pure State Labs, Inc.

package body Shall.Heartbeats with
  SPARK_Mode
is

   procedure Update (W : in out Watch; Received : Boolean; Now : Tick) is
   begin
      if Received or else not W.Running then
         W.Silent := 0;
      else
         W.Silent := Plus (W.Silent, Elapsed (W.Last, Now));
      end if;

      W.Running := True;
      W.Last := Now;
   end Update;

end Shall.Heartbeats;
