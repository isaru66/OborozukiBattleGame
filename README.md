# Oborozuki Battle

[![Build](https://github.com/isaru66/OborozukiBattleGame/actions/workflows/build.yml/badge.svg)](https://github.com/isaru66/OborozukiBattleGame/actions/workflows/build.yml)

An anime-style, side-scrolling beat 'em up for Windows. Fight from an apple orchard to a moonlit shrine, where a nine-tailed fox is waiting.

> [!NOTE]
> **This game was made entirely with GitHub Copilot.** The code, artwork, animation, music, tests and build pipeline were all created by prompting Copilot. A human chose the direction, playtested and asked for changes.
>
> [Behind the scenes in the GitHub Copilot app](docs/behind-the-scence-in-github-copilot-app.md): How Copilot drew the sprites, and how a human with a red pen helped fix them.

![Title screen with Ren the Swordman](docs/screenshots/title.jpg)

## Download and play

1. Get the ZIP for your PC from [Releases](https://github.com/isaru66/OborozukiBattleGame/releases):
   - **x64** for most PCs (Intel or AMD)
   - **ARM64** for Windows on Arm, such as Snapdragon laptops
2. Extract it, keeping the `.exe` and `.pck` files together.
3. Run `Oborozuki Battle.exe`. It plays offline, with no installation or account.

The game isn't code-signed, so Windows may show a warning the first time you run it.

## Heroes

| Ren, the Swordman | Sumire, the Magician |
|---|---|
| ![Ren's burst attack, Thousand Petal Charge](docs/screenshots/burst-ren.jpg) | ![Sumire's burst attack, Starfruit Storm](docs/screenshots/burst-sumire.jpg) |
| Fast slash combos, a launcher and a spin that hits both sides. | Staff attacks up close, plus fire, ice and lightning cast with key combos. |

Sumire's spells use fighting-game inputs. A guide below the action lights up each correct key and suggests a good spell for the moment.

![Sumire casting, with the spell guide along the bottom](docs/screenshots/spell-guide.jpg)

## Areas and bosses

| Area | What to expect |
|---|---|
| **Orchard Gate** | Rhinoceros beetles, moths and an ambush from behind |
| **Windmill Bridge** | The Moth Queen, who can only be hit while she dives |
| **Foxfire Shrine** | The Nine-Tailed Fox, a 990 HP boss with three forms |

**The Moth Queen** fires her Moonbeam Lance once she drops below half health.

![The Moth Queen firing a beam at Ren](docs/screenshots/moth-queen.jpg)

**The Nine-Tailed Fox** starts with three tails, then six. At nine she becomes Tsukiyo, a priestess with a golden bell.

| Six tails | Tsukiyo |
|---|---|
| ![The six-tailed fox surrounded by blue flames](docs/screenshots/nine-tailed-fox.jpg) | ![Tsukiyo throwing a blade of moonlight](docs/screenshots/tsukiyo.jpg) |

## Features

- Level up to 10, spend stat points and equip cards dropped by enemies
- Fill the burst gauge for an invincible special attack
- Earn style grades during fights and a rank from D to S for each area
- Easy, Normal and Hard difficulty
- Keyboard and Xbox-style gamepad support

![Hero screen with stats and equipped cards](docs/screenshots/hero-and-cards.jpg)

## Controls

| Action | Keyboard | Gamepad |
|---|---|---|
| Move | Left / Right | D-pad or left stick |
| Light attack | Z | X |
| Heavy attack | X | Y |
| Spin (Ren) | V | B |
| Cast (Sumire) | V | LB |
| Burst, when the gauge is full | B | RT |
| Jump | Space | A |
| Dodge | Shift | RB |
| Pause | Esc | Start |

**Sumire's spells:** press V, then enter one of these within 1.5 seconds, with no more than 0.25 seconds between keys. The arrows are for facing right.

| Spell | Keys | Effect |
|---|---|---|
| Ember | ↓ ↓ + Z | Free, and restores SP when it hits |
| Lightning Bolt | ↓ ↘ → + Z | Long range, with extra damage to chilled enemies |
| Frost Bloom | ↓ ↓ + X | Freezes a group of enemies |

The [player guide](README.txt) covers every move, boss attack and save detail.

## Build from source

You need [Godot 4.8 stable](https://godotengine.org/download/archive/4.8-stable/). Open `project.godot` and press F5 to play.

To run the tests from a terminal, using the Godot console executable:

```powershell
godot --headless --import
godot --headless --script tests/run.gd
```

To export, install the Godot 4.8 export templates first:

```powershell
mkdir dist/x64
godot --headless --export-release "Windows x64" "dist/x64/Oborozuki Battle.exe"
```

For Windows on Arm, use the `Windows ARM64` preset.

GitHub Actions tests the game, builds both versions and starts each one on a matching Windows machine for every push to `main`. Pushing a tag such as `v1.0.0` also publishes both ZIPs as a release.

## Credits

- Made with [GitHub Copilot](https://github.com/features/copilot) and [Godot Engine](https://godotengine.org/)
- [Kanit](https://github.com/cadsondemak/kanit) font, under the [SIL Open Font License](ui/OFL.txt)

Inspired by *Ragnarok Battle Offline*. This is an independent project with its own characters and artwork, and is not affiliated with or endorsed by the makers of Ragnarok Online or Ragnarok Battle Offline.
