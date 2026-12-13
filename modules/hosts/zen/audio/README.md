# Zen audio

```text
Zen Audio ─┬─ Headphone EQ ──────────────── MOTU 1/2
           └─ Speaker EQ ── Crossover ─┬── MOTU 3/4 (monitoring sum)
                                      └── MOTU 5/6 (optional high-pass band 8)
```

From the repo root:

```sh
zen-audio tune headphones
zen-audio tune speaker-eq
zen-audio tune speakers  # Crossover
```

Use **Export → File** to save to the path printed by the command. Closing
the GUI reloads the saved preset for this session. Your next rebuild includes it.

Tweeters start off. Use `zen-audio tweeters on`, `off`, or `status`.
