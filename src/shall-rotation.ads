--  SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
--  SPDX-FileCopyrightText: 2026 Pure State Labs, Inc.

--  "The lead pump shall change after each cycle, and a pump that is out of
--  service shall be skipped."
--
--  Spreads the wear over any number of identical units.

generic
   type Unit is (<>);
package Shall.Rotation with
  Pure,
  SPARK_Mode
is

   type Availability is array (Unit) of Boolean;

   type Choice (Found : Boolean := False) is record
      case Found is
         when True =>
            Chosen : Unit;

         when False =>
            null;
      end case;
   end record;

   function Is_Next
     (Last, Candidate : Unit; Available : Availability) return Boolean
   is
     (Available (Candidate)
      and then
        (if Candidate > Last
         then (for all U in Unit =>
                 (if U > Last and then U < Candidate then not Available (U)))
         else (for all U in Unit =>
                 (if U > Last or else U < Candidate then not Available (U)))))
   with Global => null;
   --  Candidate is available, and going round in a circle from Last there is
   --  no other available unit before it.

   function Next (Last : Unit; Available : Availability) return Choice
   with
     Global => null,
     Post   =>
       --  It finds a unit whenever there is one.
       Next'Result.Found = (for some U in Unit => Available (U))

       --  And it is the right one.
       and then (if Next'Result.Found
                 then Is_Next (Last, Next'Result.Chosen, Available));
   --  The unit whose turn it is after Last. Last is picked again only if it is
   --  the only one available.

end Shall.Rotation;
