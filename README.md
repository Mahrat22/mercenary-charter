# Mercenary Charter

A turn-based strategy game about running a company of mercenaries, built in **Godot 4** with **GDScript**.
Side project, in development since September 2026 (current version 0.3.3).

> This repository is a **showcase**: screenshots, the architecture, how the game is tested, and a few
> source files. The full source is private because the game is being prepared for a commercial release.
> **Access to the full repository or a live walkthrough is available on request.**

![Battle: choosing an action](screenshots/4-battle-actions.jpg)

## The game

You lead a small mercenary company under a guild charter. You take contracts from town boards (escorts,
clearing bandit camps, bounties, guarding villages), march the roads, and fight turn-based battles on a hex
grid. You also have to pay your men and keep them fed and healthy. Men who die stay dead. You climb the guild's
ranks from F to S.

The world runs on its own simulation. Towns and villages earn and spend wealth, raiders and patrols travel the
roads, and contracts come from what is actually happening in the world, not from a random list of jobs.

| World map | Contract board |
|---|---|
| ![World map](screenshots/1-world-map.jpg) | ![Contract board](screenshots/2-contract-board.jpg) |
| **Town** | **Placing your men before a fight** |
| ![Town](screenshots/3-town.jpg) | ![Deployment](screenshots/5-deployment.jpg) |

## In numbers

| | |
|---|---|
| Game code | ~86,000 lines of GDScript across 160 scripts |
| Test code | 300+ automated test suites (~95,000 lines), all runnable headless |
| Content | 8 regions, 8 towns, 28 villages; contracts, enemies, items and skills defined as data files |
| Tooling | Python scripts for test runs, builds and the art/audio asset pipeline |
| Builds | Playable Windows builds exported from Godot |

## Architecture

```mermaid
flowchart TB
    subgraph Autoloads["Global services (autoloads)"]
        Campaign["Campaign<br/>game loop and current run"]
        GameState["GameState"]
        Audio["AudioManager"]
    end

    subgraph World["World simulation (scripts/world)"]
        WorldState["WorldState<br/>daily tick: wealth, parties, raids"]
        Contracts["Contracts<br/>read off the world state"]
        Travel["Travel<br/>days, food, road events"]
        Guild["Guild ranks F to S"]
        Save["SaveGame<br/>versioned saves and upgrades"]
    end

    subgraph Company["Company (scripts/company)"]
        Roster["Members, wages, injuries,<br/>skills and equipment"]
    end

    subgraph Combat["Combat (scripts/combat)"]
        Battle["Battle controller"]
        Rules["CombatRules"]
        Pathing["Pathing<br/>Dijkstra, zone of control"]
        AI["TacticalAI<br/>utility-based decisions"]
        Odds["BattleOdds<br/>win-chance estimate"]
    end

    Data[("Data files<br/>.tres / .json")]
    UI["UI screens (scripts/ui)"]

    Campaign --> WorldState
    Campaign --> Company
    WorldState --> Contracts
    Contracts --> Battle
    Travel --> WorldState
    Battle --> Rules
    Battle --> Pathing
    Battle --> AI
    AI --> Pathing
    Battle --> Roster
    Guild --> Roster
    Save --> WorldState
    Save --> Roster
    Data --> WorldState
    Data --> Battle
    UI --> Campaign
```

Some design choices:

- **The world is simulated, not scripted.** Once a day every place recovers some wealth, buys parties
  (caravans, raiders, patrols) when it can afford them, and those parties travel and resolve when they
  arrive. Contracts are generated *from* that state. A raid on a village is real before you are offered
  money to stop it.
- **Enemy AI is utility-based.** Each turn an enemy scores every action it could take, drops the ones that
  make no sense, and picks one at random weighted by score. It plays well but is not predictable.
- **Movement has two costs.** Every route tracks action points (this turn) and fatigue (this battle)
  separately, and the pathfinder marks routes that break away from an enemy, which provokes a free attack.
- **Content is data.** Contracts, enemies, items, skills and regions are Godot resource files, so new
  content does not need code changes.
- **Saves are versioned.** Older saves are upgraded on load, and dedicated tests load old save files to
  make sure they keep working.

## Testing

Every system has its own test suite. A suite is a GDScript program that starts the real game headlessly
(no window), drives it, checks results, and exits with code 0 on success. Some suites play whole battles
or many in-game months to measure things like win rates and how long food lasts.

Many suites start from a bug found in playtesting and lock the fix in place. Each suite declares how many
checks it expects, so a test that silently stops checking things fails as well.

```
godot --headless --path . --script res://tests/food_days_test.gd
```

A Python runner runs the suites one after another, keeps their logs and timings, and reports the failures.

## Code samples

| File | What it shows |
|---|---|
| [`code-samples/hex.gd`](code-samples/hex.gd) | Hex grid maths: axial coordinates, distance, lines and pixel conversion with correct cube rounding |
| [`code-samples/pathing.gd`](code-samples/pathing.gd) | Movement: Dijkstra over the battlefield with two costs, zone of control and walking through your own line |
| [`code-samples/food_days_test.gd`](code-samples/food_days_test.gd) | A regression test written after a playtest bug: food ran out faster than the screen said |

## Tech

Godot 4 · GDScript · Python · Git
