# Marrow

Keeps a folder of linked notes honest.

If agents write into your notes, the notes rot in quiet ways: a link to a page that was renamed, a source that was
edited after it was filed, a page the index forgot, an entry filed twice, a sentence in characters you cannot see but
a model can. Marrow reads the whole folder and tells you. A wiki of 6,300 files takes it about a second.

```
$ marrow ~/notes
marrow: 6 things to fix (6 pages, 11 links, 1 of 2 sources still as filed)

  Evidence that is not what was filed: 1
      sources/solar-survey.md

  Characters nobody can see: 1
      notes/panels.md:12

  Links to pages that are not there: 2
      notes/batteries.md:12   notes/cell-chemistry. Did you mean notes/chemistry/cell-chemistry.md?
      notes/inverters.md:10   notes/grid-tie

  The index is out of step: 2
      index.md:6   notes/batteries.md is listed twice
      notes/panels.md   missing from index.md

  Pages nothing links to: 1
      notes/chemistry/cell-chemistry.md
```

It never changes a file. It has no network and cannot start a program: the [Blood](https://blood-lang.org) compiler
refuses to build it if either sneaks in, and `sh test/powers.sh` tries both.

## Start

```bash
blood build marrow.main -o ./marrow
```

```bash
./marrow --start > ~/notes/marrow.txt
```

Open `marrow.txt`, say where your pages and sources are, and run `marrow ~/notes`.

| It says | Exit code |
|---|---|
| Nothing to fix | 0 |
| Something to fix | 1 |
| I could not check, and this is why | 2 |

## What it looks for

To fix:

- **Links that lead nowhere**, both `[[page]]` and `[text](path)`. Links inside code do not count.
- **An index out of step**: pages it forgot, and pages it lists twice.
- **Front matter that breaks your rules**: missing fields, unknown types and tags, days that do not exist.
- **Sources that are not there.**
- **Evidence that changed.** A source file can carry the `sha256` of its own text. Marrow works it out again.
- **Characters nobody can see**: zero width, direction changing and tag characters.

Worth a look: two pages with the same title, sources without a fingerprint, and pages nothing links to.

## A gate for agents

Let an agent work on a copy of the notes, and take its work only when Marrow says 0.

- `--rules FILE` reads the rules from a place the agent cannot write to. Otherwise it could loosen them.
- `--known FILE` takes an earlier `--json` answer. What was wrong before does not count, and anything new does. When
  old problems are gone it says so, and you write the list again.

```bash
marrow --json ~/notes > known.jsonl
```

```bash
marrow --rules rules.txt --known known.jsonl ~/notes
```

## What it cannot do

- It checks that a source is there and unchanged, not that the page tells the truth about it.
- Whoever can change a source can also change the fingerprint next to it. Git history shows that, Marrow does not.
- It reads the simple part of YAML that notes use: `name: value`, `name: [a, b]` and lists with `- `.
- It does not follow web links.

## Tests

```bash
blood test
```

```bash
sh test/e2e.sh
```

```bash
sh test/powers.sh
```

MIT
