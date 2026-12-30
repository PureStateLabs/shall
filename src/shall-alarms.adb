--  SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
--  SPDX-FileCopyrightText: 2026 Pure State Labs, Inc.

package body Shall.Alarms with
  SPARK_Mode
is

   procedure Update (A : in out Alarm; Cause, Acknowledge : Boolean) is
      Dealt_With : constant Boolean :=
        A.Current = Seen or else (A.Current = Unseen and then Acknowledge);
   begin
      if Cause then
         A.Current := (if Dealt_With then Seen else Unseen);
      elsif Dealt_With then
         A.Current := Off;
      end if;
   end Update;

end Shall.Alarms;
