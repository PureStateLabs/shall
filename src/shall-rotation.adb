--  SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
--  SPDX-FileCopyrightText: 2026 Pure State Labs, Inc.

package body Shall.Rotation with
  SPARK_Mode
is

   function Next (Last : Unit; Available : Availability) return Choice is
   begin
      for U in Unit loop
         if U > Last and then Available (U) then
            return (Found => True, Chosen => U);
         end if;

         pragma
           Loop_Invariant
             (for all V in Unit'First .. U =>
                (if V > Last then not Available (V)));
      end loop;

      for U in Unit loop
         if U <= Last and then Available (U) then
            return (Found => True, Chosen => U);
         end if;

         pragma
           Loop_Invariant
             (for all V in Unit'First .. U =>
                (if V <= Last then not Available (V)));
      end loop;

      return (Found => False);
   end Next;

end Shall.Rotation;
