--  SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
--  SPDX-FileCopyrightText: 2026 Pure State Labs, Inc.

--  "The pump shall start at or above <high> and stop at or below <low>."
--
--  Two thresholds with a gap between them, so an output does not chatter when
--  the reading hovers around one value.

generic
   type Value is (<>);
package Shall.Levels with
  Pure,
  SPARK_Mode
is

   function On_When_High
     (Was_On : Boolean; Reading, Low, High : Value) return Boolean
   is
     (if Reading >= High then True elsif Reading <= Low then False else Was_On)
   with
     Global => null,
     Pre    => Low < High,
     Post   =>
       (if Reading >= High then On_When_High'Result)
       and then (if Reading <= Low then not On_When_High'Result)
       and then (if Reading > Low and then Reading < High
                 then On_When_High'Result = Was_On);
   --  For emptying, cooling or venting: on when high, off when low.

   function On_When_Low
     (Was_On : Boolean; Reading, Low, High : Value) return Boolean
   is
     (if Reading <= Low then True elsif Reading >= High then False else Was_On)
   with
     Global => null,
     Pre    => Low < High,
     Post   =>
       (if Reading <= Low then On_When_Low'Result)
       and then (if Reading >= High then not On_When_Low'Result)
       and then (if Reading > Low and then Reading < High
                 then On_When_Low'Result = Was_On);
   --  For filling or heating: on when low, off when high.

end Shall.Levels;
