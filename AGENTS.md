# Markdown Style

- Keep each prose paragraph and list item on one source line; do not hard-wrap text at an arbitrary column.
- Keep each frontmatter `description` value on one source line; do not use a multi-line YAML block scalar or continuation lines.
- Use title case for headings: capitalize the first and last words, the first word after a colon, and major words; lowercase articles, coordinating conjunctions, and prepositions elsewhere. Preserve proper names, acronyms, and literal identifiers. Artifact headings specified by a contract must match it exactly, including casing.
- Preserve meaningful Markdown structure and content, including frontmatter, headings, lists, tables, links, code blocks, templates, and intentional hard breaks.
- Run `npm ci` with Node.js 24, then `make format` to format Markdown, JSON, YAML, and POSIX shell.
- Apply heading capitalization yourself; `make format` does not change heading case.
