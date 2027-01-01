# News Crossword

A small mobile crossword made from one day's real news. Built with Godot 4.8 and GDScript.

**Play it: https://kbsanchai.github.io/news-crossword-game/**

This is the playable screen only. The puzzles, their clues and the scores of the three AI fans come from a separate Python project,
and the game shows them exactly as they are. It never changes a puzzle or makes up a score.

## How to play

- Tap a square to choose its word. Tap it again to switch between across and down.
- Type with the letter buttons, or with a real keyboard on a computer.
- A correct word locks and takes its topic's colour: green for sports, pink for entertainment, blue for current affairs.
- **Hint** fills in one letter. Words that needed a hint don't count in your score.
- At the end, compare your score with the three AI fans and open the news story behind each word.

Progress is saved on your own device.

## Run it

1. Install [Godot 4.8](https://godotengine.org/download).
2. Import `project.godot` and press F5.

## Add puzzles

Put the `.json` files in `puzzles/`. Each one is checked when the game starts, and a broken file shows a message instead of stopping
the game. For the website, export the Web preset to `docs/index.html` again and push.

## Tests

```
godot --headless --path . -s res://tests/run_tests.gd
godot --path . -s res://tests/run_screen_tests.gd
```

The first checks the crossword rules. The second opens the real game and presses its buttons. Both use the made-up puzzle in
`tests/fixture.json`, which is not part of the published game.

## Where things are

| Folder | What is in it |
|---|---|
| `puzzles/` | The puzzle files |
| `scripts/puzzle_rules.gd`, `puzzle_game.gd` | The crossword rules and one game in progress, with no screen code |
| `scripts/`, `scenes/` | The Home, Play and Results screens |
| `web/` | The page shown while the website loads |
| `tools/` | Python scripts that draw the art and make the sounds |
| `docs/` | The exported website |

The art and sounds are made by the scripts in `tools/`. The text uses Godot's built-in font.
