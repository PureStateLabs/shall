--  SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
--  SPDX-FileCopyrightText: 2026 Pure State Labs, Inc.

--  Checks every block against a second, simpler model. Contracts are switched
--  on as well, so each call is also checked against its own postcondition.

with Ada.Command_Line;
with Ada.Numerics.Discrete_Random;
with Ada.Text_IO;
with Interfaces;
with Shall;
with Shall.Alarms;
with Shall.Cycling;
with Shall.Deadlines;
with Shall.Heartbeats;
with Shall.Holds;
with Shall.Interlocks;
with Shall.Levels;
with Shall.Rotation;
with Shall.Slew;
with Shall.Voting;

procedure Test_Shall is
   use type Shall.Tick;
   use type Interfaces.Integer_32;
   use type Interfaces.Integer_64;

   subtype Big is Interfaces.Integer_64;

   Checks, Failures : Natural := 0;

   procedure Check (Ok : Boolean; Name : String) is
   begin
      Checks := Checks + 1;
      if not Ok then
         Failures := Failures + 1;
         if Failures <= 20 then
            Ada.Text_IO.Put_Line ("FAILED: " & Name);
         end if;
      end if;
   end Check;

   subtype Percent is Integer range 0 .. 99;
   package Random_Percent is new Ada.Numerics.Discrete_Random (Percent);
   package Random_Tick is new Ada.Numerics.Discrete_Random (Shall.Tick);
   package Random_Value is new
     Ada.Numerics.Discrete_Random (Interfaces.Integer_32);

   Dice  : Random_Percent.Generator;
   Ticks : Random_Tick.Generator;
   Ints  : Random_Value.Generator;

   function Chance (P : Percent) return Boolean is
     (Random_Percent.Random (Dice) < P);

   function To_Tick (Time : Big) return Shall.Tick is
     (Shall.Tick (Time mod 2**32));

   function Capped (Time : Big) return Shall.Tick is
     (Shall.Tick (Big'Min (Time, Shall.Max_Span)));

   --  Mostly short gaps, sometimes none, now and then a very long one.
   function Gap return Big is
     (if Chance (2) then Big (Random_Tick.Random (Ticks))
      elsif Chance (10) then 0
      else Big (Random_Tick.Random (Ticks) mod 3_000));

   Near_The_Wrap : constant Big := 2**32 - 40_000;

   procedure Test_Clock is
   begin
      Check (Shall.Elapsed (Shall.Tick'Last - 4, 10) = 15, "elapsed, wrap");
      Check (Shall.Elapsed (7, 7) = 0, "elapsed, no time");
      Check (Shall.Plus (Shall.Max_Span, 1) = Shall.Max_Span, "plus, full");
      Check (Shall.Plus (1, Shall.Tick'Last) = Shall.Max_Span, "plus, huge");
      Check (Shall.Plus (2, 3) = 5, "plus");
   end Test_Clock;

   procedure Test_Holds is
      use Shall.Holds;
      T     : Timer;
      Time  : Big := Near_The_Wrap;
      Since : Big := 0;
      Was   : Boolean := False;
      Held  : Big := 0;
      Prev  : Big := Time;
   begin
      for I in 1 .. 200_000 loop
         declare
            Now_True : constant Boolean := (if Was then Chance (90) else Chance (30));
         begin
            if Now_True and then Was then
               Held := Big'Min (Held + (Time - Prev), Shall.Max_Span);
            else
               Since := Time;
               Held := 0;
            end if;
            Update (T, Now_True, To_Tick (Time));
            Check (Held_For (T) = Shall.Tick (Held), "holds, time");
            Check (Reached (T, 5_000) = (Now_True and then Held >= 5_000), "holds, limit");
            Check (Held = Big'Min (Time - Since, Shall.Max_Span) or else not Now_True, "holds, model");
            Was := Now_True;
            Prev := Time;
            Time := Time + Gap;
         end;
      end loop;
   end Test_Holds;

   procedure Test_Deadlines is
      use Shall.Deadlines;
      M     : Monitor;
      Time  : Big := Near_The_Wrap;
      Start : Big := 0;
      Model : Status := Idle;
      Limit : constant Shall.Span := 4_000;
   begin
      for I in 1 .. 200_000 loop
         declare
            Trigger  : constant Boolean := Chance (20);
            Response : constant Boolean := Chance (25);
         begin
            case Model is
               when Idle =>
                  if Trigger and then not Response then
                     Model := Waiting;
                     Start := Time;
                  end if;
               when Waiting =>
                  if Time - Start > Big (Limit) then
                     Model := Missed;
                  elsif Response then
                     Model := Idle;
                  end if;
               when Missed =>
                  null;
            end case;
            Update (M, Trigger, Response, Limit, To_Tick (Time));
            Check (State (M) = Model, "deadlines, state");
            if Model = Waiting then
               Check (Waited (M) = Capped (Time - Start), "deadlines, waited");
            elsif Model = Missed and then Chance (30) then
               Reset (M);
               Model := Idle;
               Check (State (M) = Idle, "deadlines, reset");
            end if;
            Time := Time + Gap;
         end;
      end loop;
   end Test_Deadlines;

   procedure Test_Heartbeats is
      use Shall.Heartbeats;
      W    : Watch;
      Time : Big := Near_The_Wrap;
      Last : Big := Time;
   begin
      Check (not Is_Lost (W, 0), "heartbeats, not started");
      for I in 1 .. 200_000 loop
         declare
            Beat : constant Boolean := Chance (20);
         begin
            if Beat then
               Last := Time;
            end if;
            Update (W, Beat, To_Tick (Time));
            Check (Silent_For (W) = Capped (Time - Last), "heartbeats, time");
            Check (Is_Lost (W, 10_000) = (Time - Last >= 10_000), "heartbeats, lost");
            Time := Time + Gap;
         end;
      end loop;
   end Test_Heartbeats;

   procedure Test_Alarms is
      use Shall.Alarms;
      A          : Alarm;
      On, Seen   : Boolean := False;
   begin
      for I in 1 .. 200_000 loop
         declare
            Cause : constant Boolean := Chance (30);
            Ack   : constant Boolean := Chance (30);
         begin
            Seen := On and then (Seen or else Ack);
            On := Cause or else (On and then not Seen);
            Seen := On and then Seen;
            Update (A, Cause, Ack);
            Check (Is_On (A) = On, "alarms, on");
            Check (Is_Acknowledged (A) = Seen, "alarms, acknowledged");
         end;
      end loop;
   end Test_Alarms;

   procedure Test_Levels is
      subtype Small is Integer range 0 .. 12;
      package Tank is new Shall.Levels (Small);
      Expect : Boolean;
   begin
      for Low in Small loop
         for High in Low + 1 .. Small'Last loop
            for Reading in Small loop
               for Was in Boolean loop
                  Expect := Reading >= High or else (Was and then Reading > Low);
                  Check (Tank.On_When_High (Was, Reading, Low, High) = Expect, "levels, high");
                  Expect := Reading <= Low or else (Was and then Reading < High);
                  Check (Tank.On_When_Low (Was, Reading, Low, High) = Expect, "levels, low");
               end loop;
            end loop;
         end loop;
      end loop;
   end Test_Levels;

   procedure Test_Interlocks is
      use Shall.Interlocks;
      I          : Interlock;
      Time       : Big := Near_The_Wrap;
      Off_Since  : Big := Time;
      Before     : Side := Off;
      Starts     : Natural := 0;
      Dead       : constant Shall.Span := 2_500;
   begin
      for N in 1 .. 200_000 loop
         declare
            Want : constant Side :=
              (if Chance (85) then Before
               elsif Chance (33) then Off
               elsif Chance (50) then Forward else Reverse_Side);
            Ask  : constant Side :=
              (if Want = Off and then Chance (60) then Forward else Want);
         begin
            Update (I, Ask, Dead, To_Tick (Time));
            Check (Before = Off or else Output (I) in Off | Before, "interlocks, jump");
            Check (Output (I) in Off | Ask, "interlocks, not asked for");
            if Before = Off and then Output (I) /= Off then
               Starts := Starts + 1;
               Check (Time - Off_Since >= Big (Dead), "interlocks, dead time");
            elsif Before = Off and then Ask /= Off then
               Check (Time - Off_Since < Big (Dead), "interlocks, waited too long");
            elsif Before /= Off and then Output (I) = Off then
               Off_Since := Time;
            end if;
            Before := Output (I);
            Time := Time + Gap;
         end;
      end loop;
      Check (Starts > 1_000, "interlocks, never started");
   end Test_Interlocks;

   procedure Test_Cycling is
      use Shall.Cycling;
      M       : Machine;
      Time    : Big := Near_The_Wrap;
      Since   : Big := Time;
      Before  : Boolean := False;
      Min_On  : constant Shall.Span := 4_000;
      Min_Off : constant Shall.Span := 7_000;
      Starts  : Natural := 0;
      Stops   : Natural := 0;
   begin
      for N in 1 .. 200_000 loop
         declare
            Fault : constant Boolean := Before and then Chance (1);
            Want  : constant Boolean :=
              not Fault and then (if Chance (80) then Before else not Before);
            On    : constant Shall.Span := (if Fault then 0 else Min_On);
            Limit : constant Big := Big (if Before then On else Min_Off);
         begin
            Update (M, Want, On, Min_Off, To_Tick (Time));
            if Is_Running (M) /= Before then
               Check (Time - Since >= Limit, "cycling, too soon");
               if Is_Running (M) then
                  Starts := Starts + 1;
               else
                  Stops := Stops + 1;
               end if;
               Since := Time;
            elsif Want /= Before then
               Check (Time - Since < Limit, "cycling, waited too long");
            end if;
            Before := Is_Running (M);
            Time := Time + Gap;
         end;
      end loop;
      Check (Starts > 1_000 and then Stops > 1_000, "cycling, never changed");
   end Test_Cycling;

   procedure Test_Voting is
      subtype Small is Integer range 1 .. 8;
      package Sensors is new Shall.Voting.Readings (Small);
      Total : Integer;
   begin
      for A in Boolean loop
         for B in Boolean loop
            for C in Boolean loop
               Total := Boolean'Pos (A) + Boolean'Pos (B) + Boolean'Pos (C);
               Check (Shall.Voting.Two_Of_Three (A, B, C) = (Total >= 2), "voting, two of three");
            end loop;
         end loop;
      end loop;
      for A in Small loop
         for B in Small loop
            for C in Small loop
               Total := A + B + C - Integer'Max (A, Integer'Max (B, C)) - Integer'Min (A, Integer'Min (B, C));
               Check (Sensors.Middle (A, B, C) = Total, "voting, middle");
            end loop;
         end loop;
      end loop;
   end Test_Voting;

   procedure Test_Rotation is
      type Fan is mod 6;
      package Turns is new Shall.Rotation (Fan);
      Ok     : Turns.Availability;
      Result : Turns.Choice;
      Expect : Fan;
      Any    : Boolean;
   begin
      for Mask in 0 .. 63 loop
         for F in Fan loop
            Ok (F) := (Mask / 2**Natural (F)) mod 2 = 1;
         end loop;
         for Last in Fan loop
            Any := False;
            Expect := Last;
            for Turn in 1 .. 6 loop
               Expect := Expect + 1;
               if Ok (Expect) then
                  Any := True;
                  exit;
               end if;
            end loop;
            Result := Turns.Next (Last, Ok);
            Check (Result.Found = Any, "rotation, found");
            if Any and then Result.Found then
               Check (Result.Chosen = Expect, "rotation, turn");
            end if;
         end loop;
      end loop;
   end Test_Rotation;

   procedure Test_Slew is
      use Shall.Slew;
      Low  : constant Value := Value'First;
      High : constant Value := Value'Last;

      procedure Try (Current, Target : Value; Step : Step_Size) is
         D : constant Big := Big (Target) - Big (Current);
         E : constant Big :=
           Big (Current) + Big'Max (-Big (Step), Big'Min (Big (Step), D));
      begin
         Check (Big (Toward (Current, Target, Step)) = E, "slew");
      end Try;
   begin
      Try (Low, High, High);
      Try (High, Low, High);
      Try (Low, High, 0);
      Try (High, High, 5);
      Try (High - 1, High, 5);
      Try (Low + 1, Low, 5);
      for I in 1 .. 200_000 loop
         declare
            S : constant Value := Random_Value.Random (Ints);
         begin
            Try (Random_Value.Random (Ints), Random_Value.Random (Ints),
                 (if S = Low then 0 else abs S));
         end;
      end loop;
   end Test_Slew;

begin
   Random_Percent.Reset (Dice, 2026);
   Random_Tick.Reset (Ticks, 2027);
   Random_Value.Reset (Ints, 2028);

   Test_Clock;
   Test_Holds;
   Test_Deadlines;
   Test_Heartbeats;
   Test_Alarms;
   Test_Levels;
   Test_Interlocks;
   Test_Cycling;
   Test_Voting;
   Test_Rotation;
   Test_Slew;

   Ada.Text_IO.Put_Line
     (Checks'Image & " checks," & Failures'Image & " failures");
   if Failures > 0 then
      Ada.Command_Line.Set_Exit_Status (Ada.Command_Line.Failure);
   end if;
end Test_Shall;
