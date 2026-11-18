# Project Context

This is a Godot 4.7.2 project using GDScript.

The game is a 2D top-down pixel-art life RPG set in modern Vietnam.

The player explores a Vietnamese neighborhood and completes
ordinary-life quests for local residents.

## Current prototype

The current project includes:

- Player movement using CharacterBody2D
- Camera2D following the player
- TileMapLayer world
- Map boundaries
- NPC interaction using Area2D
- Multi-line dialogue system
- QuestManager as an Autoload
- One bread-delivery quest
- NPC_CoLan
- NPC_KhachHang

## Scene structure

Main
- World
- Boundaries
- NPC_CoLan
- NPC_KhachHang
- Player
- UI
  - ScreenUI
    - DialogueBox
      - SpeakerName
      - DialogueText
      - ContinueHint

## Technical rules

- Use Godot 4.7.2 APIs only.
- Use GDScript with static typing where practical.
- Avoid deprecated Godot 3 or earlier APIs.
- Never invent node paths.
- Inspect main.tscn before changing a node path.
- Use tabs for GDScript indentation.
- Keep scripts modular and reasonably small.
- Do not replace working systems without explaining why.
- Preserve existing Vietnamese dialogue.
- Declare typed arrays explicitly as Array[String].
- Do not modify .tscn manually unless necessary.
- Prefer scripts for logic and Godot Editor for visual placement.
- Do not create duplicate _ready or _process functions.
- Check whether a signal is already connected before connecting it.
- Do not add paid plugins or external dependencies.

## Workflow

Before editing:

1. Inspect the relevant files.
2. Explain the current behavior.
3. List the files that need modification.
4. Propose a small implementation plan.
5. Wait for approval before applying broad architectural changes.

After editing:

1. Summarize changed files.
2. Explain how to test in Godot.
3. List expected Output logs.
4. Mention any manual editor steps.