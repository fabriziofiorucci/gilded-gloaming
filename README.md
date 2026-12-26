# The Gilded Gloaming

**A platform game in six streets for the Commodore 16. Stock machine, 16 KB, no expansion, all 7501 assembly.**

![Title screen](media/title.png)

Dusk has settled on the town and it will not lift. You are the lamplighter. Light a
lantern and the horizon turns gold. Light the next one and the gold climbs a little
higher. When every lantern in the street is burning the whole sky has turned, the gate
opens, and you may walk on to the next street.

The snuffers would rather you did not. They wander the pavements and put your lanterns
out again, and the sky darkens with every one they reach.

![A few seconds of Lamplight Lane](media/gameplay.gif)

There is a longer look at all six streets, without sound, in [media/gameplay.mp4](media/gameplay.mp4).

## The sky is the score

The same street at the start of the evening and at the end of it:

![Dusk on the left, gold on the right](media/dusk-to-gold.png)

## Getting started

| File | What it is |
| --- | --- |
| [`dist/gilded-gloaming.tap`](dist/gilded-gloaming.tap) | Tape image, for an emulator or a tape interface |
| [`dist/gilded-gloaming.prg`](dist/gilded-gloaming.prg) | The same program as a file, which starts at once in an emulator |

**In VICE:** `xplus4 -model c16 -autostart dist/gilded-gloaming.tap`

**From tape on the machine:** type `LOAD`, press play, and type `RUN` when it has loaded.
The tape takes about five and a half minutes at the C16's own speed, as there is no fast loader.

It needs a C16, a C116 or a Plus/4. PAL is what it was made for, and it adapts itself to NTSC.

## Controls

Use a joystick in either port, or the keyboard.

| | Joystick | Keys |
| --- | --- | --- |
| Walk | left, right | cursor left, right |
| Jump, higher if you hold it | up | cursor up or `Z` |
| Drop through a plank | down | cursor down |
| Throw a spark | fire | `SPACE` |
| Pause | | `P` |
| Music on and off | | `S` |

## How to play

- **Light every lantern** by touching it, or from a distance with a spark. Then find the gate.
- **The last lantern you touched** is where you start again after a mishap. A lantern lit by a spark does not count for this.
- **You have four lives.** Foes, thorns and water each take one.
- **Fifty motes** of light make an extra life.
- **Foes** can be stamped on or hit with a spark.
- **Springs** throw you far higher than you can jump.
- **Crumbling planks** give way under you and grow back later.

| Foe | Its habits |
| --- | --- |
| Snuffer | Walks the pavement and puts out any lantern it passes |
| Moth | Flutters through the air, usually where you want to jump |
| Hopper | Sits, waits, and leaps towards you |

| | Points |
| --- | --- |
| Lantern | 10 |
| Mote | 1 |
| Foe | 5 |
| Gate | 25 |

The best score is shown on the title screen until you switch the machine off.

## The six streets

![All six streets](media/streets.png)

| | Street | Lanterns |
| --- | --- | --- |
| 1 | Lamplight Lane | 10 |
| 2 | The Hushed Orchard | 9 |
| 3 | Bellwether Ridge | 9 |
| 4 | The Drowned Arcade | 9 |
| 5 | Rookery Roofs | 9 |
| 6 | Eventide Spire | 9 |

![Eventide Spire](media/eventide-spire.png)

## What the hardware is made to do

The C16 has no sprites, only two simple voices, and 16 KB for the program, the screen
and everything else. Its video chip, the TED, does have 121 colours, and it is quick to
change its mind. The game leans on that.

**Three depths of scrolling.** The street moves by two pixels a picture. The roofs of the
town behind it move at half that speed and the mountains at a quarter. The two far layers
are never redrawn on the screen. Their pixels are rolled inside the character set instead,
so a whole mountain range moves for the price of 24 characters.

**Two complete screens.** The TED can only shift the picture by up to eight pixels. After
that 900 characters and their colours have to move along, which is more than fits in one
picture. So there are two screens, each with its own colours. One is shown while the other
is made ready a column further on, a quarter at a time, and then they change places.

**Software sprites.** The lamplighter, the foes and the spark are drawn into characters of
their own, blended with whatever is behind them. There are two sets of 43 such characters,
and the set being drawn is never the set being shown, so nothing flickers.

**26 colour changes down the screen.** Every eight lines a raster interrupt changes the
background, the border and the dark colour of the scenery. This makes the sky and the
haze behind the street, and it lets the sunset spill over the edges of the picture. The water uses the
sky's colours upside down, with a ripple.

**No ROM.** Once started, the game switches the ROM off and owns the machine. It only
visits the ROM for the shapes of the letters in the panel.

**When time runs short, foes wait.** Only one foe is redrawn in each picture, and it lets
its turn go if the raster is too close. The hero never waits. In recorded runs through
all six streets, 90 to 98 of every 100 updates took a single picture, which is 50 a second.
The rest took two.

**A waltz.** Thirty-two bars in D minor on the TED's two voices, with the sound effects
borrowing one of them when they need it.

### Where the 16 KB goes

| Address | Contents |
| --- | --- |
| `$0002-$01FF` | Variables and stack |
| `$0200-$04AB` | The street, two tiles to a byte, and its foes |
| `$04B0-$05FF` | What lies under the sprites, raster colours |
| `$0600-$07FF` | Mirror and mask tables |
| `$0800-$0FFF` | Screen A, colours and characters |
| `$1000-$17FF` | Screen B, colours and characters |
| `$1800-$1FFF` | Character set, with tables in the unused characters |
| `$2000-$3FFD` | Code, graphics, streets and music |

One byte of that is still free. The start-up code and the big title letters sit where
screen B will be, and are overwritten as soon as they have done their work. That is why
the big letters are only seen once.

## Building it

You need [64tass](https://tass64.sourceforge.net/), `make` and Python 3. There are no Python packages to install.

```sh
cd src
make          # writes dist/gilded-gloaming.prg and dist/gilded-gloaming.tap
make clean    # removes the intermediate files
```

| File in `src/` | What it does |
| --- | --- |
| `main.asm` | The engine: scrolling, parallax, sprites, raster colours |
| `game.asm` | The rules: title, hero, foes, camera, panel |
| `sound.asm` | Music player and sound effects |
| `boot.asm` | The BASIC line and the unpacker |
| `tools/gfx.py` | The graphics, drawn as text |
| `tools/levels.py` | The six streets, drawn as text |
| `tools/tune.py` | The waltz |
| `tools/pack.py`, `tools/mktap.py` | Packer and tape writer |
| `tools/pilot.py`, `tools/check.py` | The tests described below |
| `tools/vmon.py`, `tools/lab.py` | Their connection to VICE |

### Drawing a street of your own

The streets are plain letters in [`src/tools/levels.py`](src/tools/levels.py), with the legend
at the top of the file. This is the start of Lamplight Lane:

```
......................ooo.......
.....................-----......
............ooo.................
..@.tf....L..t....L....s...ft...
========================..======
```

Memory is nearly full, so something may have to go for something new to fit. The
assembler says so when a street has become too big.

## Testing

The tests run the real program in VICE (`xplus4`, on your path) and press the joystick
through its monitor.

```sh
cd src
python3 tools/check.py             # 20 checks of the rules
python3 tools/pilot.py plan 5      # can street 5 be finished? (no emulator needed)
python3 tools/pilot.py back 5      # can every lantern be reached again from further on?
python3 tools/pilot.py traps 5     # is there a spot with no way out?
python3 tools/pilot.py fly 5       # finish street 5 in the emulator
```

In VICE 3.7.1 as a 16 KB PAL C16, all six streets were finished with every lantern lit, all
20 checks passed, and the tape image loaded and ran. The 20
checks also passed as a Plus/4 and as an NTSC C16.

Tested on real Commodore 16 hardware.

## Known limits

- Where a lantern or a mote stands in front of the mountains, a small square of sky shows around it.
- A sprite shares its colours with the scenery it overlaps, so the hero's coat changes a little against the hills.
- The screenshots and the film come from the emulator. The film holds each update for the same time, so the short slowdowns are not visible in it.
