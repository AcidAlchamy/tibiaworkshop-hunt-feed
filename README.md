# Tibia Workshop hunt feed

Two small scripts that send the hunting sessions you save in Tibia to your own
[Tibia Workshop](https://tibiaworkshop.com/tools/hunts/) account, so they show on your account, on a card you can
paste anywhere, and as JSON.

This repository holds everything that runs on your computer. Read it before you run it: it is about 60 lines each.

| File | For |
|---|---|
| [`feed.ps1`](feed.ps1) | Windows |
| [`feed.sh`](feed.sh) | Linux and macOS (not yet tried on a real client: tell us how it goes) |

## What it does

1. Looks at **one folder**: the one where the Tibia client saves hunting sessions
   (`Hunting_Session_<date>_<time>.json`, written when you save a session from the Hunt Analyser).
2. When a session file is new or has changed, it sends **that file**, the **character name you gave**, and your
   **Tibia Workshop API key** to `https://tibiaworkshop.com/api/hunts/ingest`.
3. Prints one line for each file it sent.

That is all of it.

## What it does not do

- It does not read, write or touch the game, its memory, its window or its network traffic.
- It does not send keys or clicks to anything.
- It does not read any file other than the hunting sessions in that one folder.
- It does not install anything, change any setting, or keep running after you close it.
- It does not send anything while Tibia is closed (Windows), and never sends the same unchanged file twice.
- It does not talk to any address other than the one above.

## What is in a session file

Only what the Hunt Analyser shows: session start, end and length, experience, loot, supplies, balance, damage,
healing, the creatures killed and the items looted. No account name, no password, no e-mail address, no character name.

## Run it

You need a Tibia Workshop account on Pro, a character you proved there, and an API key from
[your account page](https://tibiaworkshop.com/account/).

**Windows**, from this folder:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\feed.ps1 -Key "tw_your_key" -Character "Your Character"
```

**Linux and macOS:**

```sh
TW_KEY=tw_your_key TW_CHARACTER="Your Character" sh feed.sh
```

Then, in the game, open the Hunt Analyser and save the session. It is sent within half a minute.

| Option | Windows | Linux and macOS |
|---|---|---|
| Your API key | `-Key` | `TW_KEY` |
| The character the hunts belong to | `-Character` | `TW_CHARACTER` |
| Another folder than the usual one | `-Folder` | `TW_FOLDER` |
| How often to look, in seconds (30) | `-Every` | `TW_EVERY` |
| Send the newest session and stop | `-Once` | |
| Keep watching while Tibia is closed | `-Always` | |

To stop it, close the window or press Ctrl+C.

## Your key

Treat the key like a password: whoever has it can post hunts to your characters. It is sent only to
`tibiaworkshop.com`, over HTTPS. You can revoke it on your account page at any time.

## What the site does with it

A session is kept only for a character you proved is yours. Nothing is shown to anyone until you switch your feed on,
and then only the parts you ticked. You can remove any session, and deleting your account removes them all.
The details are on the [hunt feed page](https://tibiaworkshop.com/tools/hunts/).

## Licence

MIT. See [LICENSE](LICENSE).

Tibia is a game by CipSoft GmbH. Tibia Workshop is a fan project and is not run by CipSoft.
