--  SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
--  SPDX-FileCopyrightText: 2026 Pure State Labs, Inc.

--  Every generic in the library, used with a signed, a modular and an
--  enumeration type. There is nothing to run here.

with Shall.Levels;
with Shall.Rotation;
with Shall.Voting;

package Shall_Proofs with
  SPARK_Mode
is

   type Millimetres is range -1_000 .. 20_000;
   type Raw_Reading is mod 2**16;
   type Gear is (Park, Low, Drive, High);

   type Two_Pumps is (P1, P2);
   type Unit_Number is range 1 .. 8;

   package Signed_Levels is new Shall.Levels (Millimetres);
   package Modular_Levels is new Shall.Levels (Raw_Reading);
   package Named_Levels is new Shall.Levels (Gear);

   package Signed_Readings is new Shall.Voting.Readings (Millimetres);
   package Modular_Readings is new Shall.Voting.Readings (Raw_Reading);
   package Named_Readings is new Shall.Voting.Readings (Gear);

   package Pump_Rotation is new Shall.Rotation (Two_Pumps);
   package Unit_Rotation is new Shall.Rotation (Unit_Number);

end Shall_Proofs;
