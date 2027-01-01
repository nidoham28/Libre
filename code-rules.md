# code-rules.md format

## Required structure

A repository rule must define file patterns with an `Applies to:` directive immediately after the rule title:

```text
# Rule name

Applies to:
**/*.kt
**/*.kts
```

## Rules

- Put `Applies to:` immediately after the rule title.
- Use exactly one `Applies to:` directive per rule.
- The directive is case-sensitive and whitespace-sensitive.
- Prefer a fenced code block with one glob pattern per line.
- For a single pattern, the directive may use inline backticks:

```text
# Rule name

Applies to: `**/*.kt`
```

- Empty lines between the title and directive are allowed.
- Keep each rule narrow, actionable, and tied to observable file patterns.
- Do not repeat repository-wide guidance in individual rules.
