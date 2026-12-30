--  SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
--  SPDX-FileCopyrightText: 2026 Pure State Labs, Inc.

--  "The <system> shall trip when at least two of the three sensors say so."
--  "The <system> shall use the middle one of the three readings."

package Shall.Voting with
  Pure,
  SPARK_Mode
is

   function Two_Of_Three (A, B, C : Boolean) return Boolean is
     ((A and then B) or else (B and then C) or else (A and then C))
   with
     Global => null,
     Post   =>
       Two_Of_Three'Result =
         (Boolean'Pos (A) + Boolean'Pos (B) + Boolean'Pos (C) >= 2);

   generic
      type Value is (<>);
   package Readings is

      function Between (Item, Left, Right : Value) return Boolean is
        ((Left <= Item and then Item <= Right)
         or else (Right <= Item and then Item <= Left))
      with Global => null;

      function Middle (A, B, C : Value) return Value
      with
        Global => null,
        Post   =>
          (Middle'Result = A
           or else Middle'Result = B
           or else Middle'Result = C)
          and then Between (Middle'Result, A, B)
          and then Between (Middle'Result, B, C)
          and then Between (Middle'Result, A, C);
      --  The result lies between any two of the readings. One wild sensor
      --  therefore cannot push it outside what the other two say.

   end Readings;

end Shall.Voting;
