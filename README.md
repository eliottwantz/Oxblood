# BloodyReview

A native macOS app for reviewing GitHub pull requests, written in [Blood](https://github.com/anomalyco/blood).

It lists the pull requests waiting for you, shows the description, checks and conversations, and
draws the diff with syntax colors. You comment on lines, reply to and resolve threads, then send
everything as one review. A pull request in a GitHub stack shows the whole stack and steps through it
without leaving the diff. You can merge from the app too: a stacked pull request takes the open ones
below it along, and a branch with a merge queue uses it. Click the
state next to the title to make it a draft, close it or reopen it. Large diffs load when you ask for
them. `⌘K` opens a picker with every command, listed pull request and file, and a right-click opens a
menu on pull requests, files, diff lines, comments and text boxes. Unsent comments are kept on disk until you send or delete them.

## Run it

You need Blood 0.0.25 and the [GitHub CLI](https://cli.github.com), signed in with `gh auth login`.
The app does all its GitHub work through `gh` and never sees your token.

```sh
scripts/package.sh             # builds build/BloodyReview.app
scripts/package.sh --install   # also copies it to /Applications
```

The app is signed for this Mac only. To give it to someone else, sign and notarize it.

## Keys

| Key | Does |
|---|---|
| Click or drag over lines | Comment on them. Shift-click extends the range. |
| `J` / `K` | Next or previous file |
| `V` | Mark the file viewed and go to the next one |
| `[` / `]` | The pull request below or above in the stack |
| `Space` / `Shift Space` | Page down or up in the diff |
| `R` | Finish your review |
| `M` | Merge |
| `S` | Change the status: open, draft or closed |
| `⌘↩` | Add the comment, submit the review, or merge |
| `Esc` | Close the comment box or panel |
| `⌘1` / `⌘2` | Overview or Files |
| `⌘K` | Find a command, pull request or file |
| `⌘F` | Search pull requests |
| `⌘O` | Open the pull request on GitHub |
| `⌘R` | Reload |
| `⇧⌘C` | Copy the pull request's link |
| `⇧⌘M` | Copy the link as Markdown |
| `⇧⌘B` | Copy the branch name |
| `⇧⌘X` | Copy the `gh pr checkout` command |
| `⇧⌘P` | Copy the file's path |
| Right-click or Control-click | Open the menu for what's under the pointer |

The search field takes words, GitHub search terms, `owner/repo`, `owner/repo#12` or a link.

## Work on it

```sh
blood check && blood lint && blood test
blood build -o build/bloody
build/bloody --shots build/shots owner/repo#12   # draws the main screens to PNG files, sends nothing
```

`state.blood` holds the state and the pure `update`; `commands.blood` lists every
command once, for the shortcuts, the picker and the menus; `view.blood`, `diff_view.blood`, `editor.blood`
and `look.blood` draw it; `prose.blood` wraps text that has inline code;
`gh.blood` builds and runs the `gh` commands; `main.blood` connects them.

## Limits

- github.com only, and one unified diff at a time (no side-by-side view).
- Conversations, reviews and viewed marks load one page each: 60 to 100, depending on the kind.
- GitHub sends no full diff past 20,000 lines or 300 files, so a large file in a pull request that size
  can't be loaded.
- Merging can't bypass branch rules or edit the commit message.
- Diff text can't be selected. The right-click menu copies whole lines. Images aren't shown.
- VoiceOver doesn't see the comment boxes as text fields. Blood's UI package has no way to say so yet.
