--  SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
--  SPDX-FileCopyrightText: 2026 Pure State Labs, Inc.

--  Shall: proven building blocks for "shall" requirements.
--
--  Every child package answers one kind of requirement sentence. The sentence
--  is quoted at the top of the package and the contract says the same thing in
--  SPARK, so GNATprove can check that the code does what the sentence says.
--
--  Nothing here allocates memory, raises an exception, blocks, or reads a
--  clock. You pass the time in, which is also what makes it easy to test.

package Shall with
  Pure,
  SPARK_Mode
is

   type Tick is mod 2**32;
   --  A reading of a free-running counter. The unit is up to you; one
   --  millisecond is typical. The counter is allowed to wrap around to zero,
   --  which a 1 ms counter does every 49.7 days.
   --
   --  It must never run backwards. A reading one tick lower than the last one
   --  looks like almost 2**32 ticks went by, so a limit runs out and a dead
   --  time ends too early.

   Max_Span : constant := 2**31 - 1;

   subtype Span is Tick range 0 .. Max_Span;
   --  A length of time in ticks. A span stops at Max_Span instead of wrapping.

   function Elapsed (From, To : Tick) return Tick is (To - From);
   --  Ticks from one reading to a later one. The answer is right across a wrap
   --  as long as fewer than 2**32 ticks went by.

   function Plus (Left : Span; Right : Tick) return Span is
     (if Right > Max_Span - Left then Max_Span else Left + Right)
   with
     Post =>
       Plus'Result >= Left
       and then (if Right <= Max_Span - Left then Plus'Result = Left + Right
                 else Plus'Result = Max_Span);
   --  Addition that stops at Max_Span.

end Shall;
