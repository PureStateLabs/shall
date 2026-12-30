--  SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
--  SPDX-FileCopyrightText: 2026 Pure State Labs, Inc.

package body Shall.Voting with
  SPARK_Mode
is

   package body Readings is

      function Middle (A, B, C : Value) return Value is
        (if Between (A, B, C) then A
         elsif Between (B, A, C) then B
         else C);

   end Readings;

end Shall.Voting;
