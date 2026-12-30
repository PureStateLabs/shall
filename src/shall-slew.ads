--  SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
--  SPDX-FileCopyrightText: 2026 Pure State Labs, Inc.

--  "The valve shall not move by more than <step> per cycle."

with Interfaces;

package Shall.Slew with
  Pure,
  SPARK_Mode
is

   use type Interfaces.Integer_32;
   use type Interfaces.Integer_64;

   subtype Value is Interfaces.Integer_32;
   subtype Step_Size is Value range 0 .. Value'Last;

   function Distance (Left, Right : Value) return Interfaces.Integer_64 is
     (abs (Interfaces.Integer_64 (Left) - Interfaces.Integer_64 (Right)))
   with Global => null;

   function Toward (Current, Target : Value; Step : Step_Size) return Value
   with
     Global => null,
     Post   =>
       --  Never more than one step.
       Distance (Toward'Result, Current) <= Interfaces.Integer_64 (Step)

       --  Lands exactly on the target when it is within reach.
       and then (if Distance (Target, Current) <= Interfaces.Integer_64 (Step)
                 then Toward'Result = Target)

       --  Otherwise a full step in the right direction, with no overshoot.
       and then (if Distance (Target, Current) > Interfaces.Integer_64 (Step)
                 then Distance (Target, Toward'Result) =
                        Distance (Target, Current)
                        - Interfaces.Integer_64 (Step));
   --  Works over the whole 32-bit range without overflow.

end Shall.Slew;
