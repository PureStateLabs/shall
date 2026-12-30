# shall

One small Ada/SPARK package for each kind of "shall" sentence, all of it proven
with GNATprove. Here are four real rules, and what they look like in code.

### `Shall.Holds`

> If electrical power at a panoramic irradiator is lost for longer than 10
> seconds, the sources must automatically return to the shielded position.

10 CFR 36.37(a), Nuclear Regulatory Commission

```ada
Shall.Holds.Update (Outage, Condition => not Power, Now => Clock);
Shield_Sources := Shall.Holds.Held_For (Outage) > 10_000;
```

### `Shall.Deadlines`

> An operator, using an inherent entrapment protection system that does not
> measure or monitor the actual position of the door, shall initiate reversal of
> the door and shall open the door a minimum 2 inches (50.8 mm) when the closed
> position limit device is not actuated within 30 seconds or less following the
> initiation of the close cycle.

16 CFR 1211.7(b)(8)(i), Consumer Product Safety Commission

```ada
Shall.Deadlines.Update
  (Closing, Trigger => Close, Response => Closed_Limit, Limit => 30_000, Now => Clock);
Reverse_Door := Shall.Deadlines.State (Closing) = Missed;
```

### `Shall.Heartbeats`

> All alerters shall provide an audio alarm upon expiration of the timing cycle
> interval. An alerter on a locomotive that is placed in service for the first
> time on or after June 10, 2013, shall display a visual indication to the
> operator at least five seconds prior to an audio alarm.

49 CFR 229.140(c), Federal Railroad Administration

```ada
Shall.Heartbeats.Update (Alerter, Received => Operator_Acts, Now => Clock);
Light := Shall.Heartbeats.Is_Lost (Alerter, Limit => Cycle - 5_000);
Horn  := Shall.Heartbeats.Is_Lost (Alerter, Limit => Cycle);
```

### `Shall.Alarms`

> (vi) Visually annunciate until the alarm is manually acknowledged and the
> alarm condition is cleared; (vii) Audibly annunciate until manually
> acknowledged; (viii) Not prevent annunciation of subsequent alarms because of
> previous alarm acknowledgement; and (ix) Automatically reset to the normal
> operating condition only after the alarm has been manually acknowledged and the
> alarm condition is cleared.

46 CFR 62.25-20(e)(1), Coast Guard

```ada
Shall.Alarms.Update (Alarm, Cause, Acknowledge);
Light := Shall.Alarms.Is_On (Alarm);
Horn  := Light and then not Shall.Alarms.Is_Acknowledged (Alarm);
```

These four are in `examples/src/four_rules.ads`, along with a lift station with
two pumps written from seven requirements, and the proof covers all seven. They
show what the packages are for.
Using them does not mean that you meet the rule.

### The rest

| Package | For |
|---|---|
| `Shall.Levels` | start at or above high, stop at or below low |
| `Shall.Interlocks` | never both on, with a pause in between |
| `Shall.Cycling` | run for a minimum time, then stay off for a minimum time |
| `Shall.Voting` | two out of three sensors, or the middle reading |
| `Shall.Rotation` | take turns, and skip one that is out of service |
| `Shall.Slew` | not more than one step per cycle |

## Proof and tests

GNATprove 16.2.0 proves all 165 checks at level 2, nothing assumed. We broke the
code on purpose 30 times and it caught every one. The tests compare each package
with a simpler version of itself, 2,326,803 checks.

```
alr build
alr exec -- gprbuild -P embedded/embedded.gpr
alr with gnatprove
alr exec -- gnatprove -P proofs/proofs.gpr -U --level=2
cd tests && alr build && ./bin/test_shall
```

## On a microcontroller

`embedded/embedded.gpr` also builds with the ARM compiler from Alire
(`gnat_arm_elf` 15.2.1):

```
gprbuild -P embedded/embedded.gpr --target=arm-eabi --RTS=light-cortex-m0
```

At `-Os` with checks off, the packages that aren't generic come to 944 bytes of
code on a Cortex-M0 and 852 bytes on a Cortex-M4F. A generic only takes space
where you use it, and the two-pump lift station example is 682 bytes.

## Good to know

- You pass the time in. The clock can wrap around (a 32-bit millisecond clock
  does, every 49.7 days) and the times still come out right.
- The clock must never run backwards, though. One tick back looks like weeks went
  by, so a limit runs out and a dead time ends too early.
- The proof is for one call at a time, so call `Update` every cycle.
- No heap, no exceptions, no tasks. Every package is `Pure`, and
  `embedded/embedded.gpr` builds the library and the examples with run-time
  checks off under `pragma Restrictions` for no heap, no secondary stack, no
  exceptions, no tasks, no recursion, no floating point and no elaboration
  code.
- Not certified, and not run on real equipment.

Made by Pure State Labs, Inc. If we got a sentence wrong, please open an issue.
Apache 2.0 with the LLVM exception.
