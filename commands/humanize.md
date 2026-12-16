---
description: Humanize text while preserving its meaning
argument-hint: "[text or file path]"
---

When available, invoke the `sdlc-humanize` skill. If unavailable, humanize the text directly. Return only the humanized text. The text or file path, if any: $ARGUMENTS

In Pi, if the arguments are inline text, ask the user to paste the original text in a follow-up before rewriting it; Pi's template expansion can alter quotes and whitespace. A file path can be used directly.
