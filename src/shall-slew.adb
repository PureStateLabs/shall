--  SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
--  SPDX-FileCopyrightText: 2026 Pure State Labs, Inc.

package body Shall.Slew with
  SPARK_Mode
is

   function Toward (Current, Target : Value; Step : Step_Size) return Value is
   begin
      if Distance (Target, Current) <= Interfaces.Integer_64 (Step) then
         return Target;
      elsif Target > Current then
         return Current + Step;
      else
         return Current - Step;
      end if;
   end Toward;

end Shall.Slew;
