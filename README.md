# Oxblood

A native macOS app for GitHub: pull requests, repositories, Actions, releases and tags. Written in
[Blood](https://github.com/anomalyco/blood).

- **Pull requests.** The sidebar lists the ones waiting for you. Read the description, checks and
  conversations, comment on lines of a diff with syntax colors, reply to and resolve threads, then send
  everything as one review, or send a comment right away.
  Suggest a change by editing the lines in place. Read diffs in one column or side by side, with or without
  whitespace changes, and show the lines around a change or the whole file. Attach images and videos to comments, reviews and the description: choose them, paste them
  or drop them on the window. They show as previews while you write. See its commits one by one, only what's new since
  you last reviewed it, and who reviews it, and ask someone to. Merge, make it a draft, close it or reopen it. A pull request in a GitHub
  stack shows the whole stack, and merging it takes the open ones below it along. Large diffs load when
  you ask for them. What checks say about a line shows under it, and changed images show before and after.
  Edit, delete and react to comments, edit the title, set labels and assignees, and step through the conversations
  that are still open. A branch that's behind can be updated, the merge commit's message edited, and the branch deleted
  once it's merged. Open a new pull request from a comparison. Unsent comments are kept on disk until you send or delete them,
  and so is what you're still writing when you quit. Merged and closed ones take comments too.
  The ones you've opened are kept on disk, so they open at once and catch up with GitHub a moment later.
- **Repositories.** Overview has the whole README, the newest commit with how its checks went, and beside
  them what there is to know: topics, stars, license, latest release, contributors and languages. Code is
  one file tree, on any branch or tag, with the last commit of each file. Folders open in place, and the
  tree moves to the side when you open a file. Commits is the history of a branch or tag, or of one file.
  Pull requests can be filtered by author, label or words.
  A commit has its message, authors, checks, pull request and diff, and opens the code as it was then.
  Blame shows who last changed each line of a file. Compare shows what one branch, tag or commit has that
  another doesn't, and a release leads to its changes since the one before.
  Markdown is rendered, and its links to other files open in the app. So do GitHub links to pages the app
  has, and numbers like `owner/repo#12` or `#12`; an issue's number opens on GitHub. Pictures that GitHub
  hosts are shown, also from private repositories. Others stay links, so that no other server learns what
  you read. **Clone** copies a `gh`, `git` or `jj` clone command. The app never runs them or touches a checkout.
- **Actions.** See a repository's runs, one workflow at a time if you like. A run opens on the job that
  failed, with its log at the error, and updates while it runs. With write access you can run it again or
  cancel it. A check on a pull request opens its run. The bell on a run that's going on tells you when it ends.
- **Releases and tags.** One list, newest first, with the tags that aren't releases among those that are.
  Read the notes, download the files in your browser, or browse the code as it was.

`oxblood://` links open a page from anywhere on the Mac: `oxblood://owner/repo#12`, or any github.com address after
`oxblood://`, like `oxblood://github.com/owner/repo/pull/12`. They only open pages.

When a new version is out, a toast in the bottom right corner says so. **Download** gets it and checks its signature, and then
**Restart** reopens the app. The ✕ hides it until the next day, and **What's new** can skip that version for good. To look yourself, choose
**Check for Updates…** in the Oxblood menu.

A notification tells you when someone asks for your review, reviews or comments on your pull request, replies to you
in a conversation about code, or when your checks fail. Each has a switch in the settings. The Dock icon counts the reviews
waiting for you. Clicking a notification opens its page. The app has to be
open for them, and macOS asks for your permission at the first one.

`⌘K` opens a picker with every command, listed pull request and file, and a right-click opens a menu on
nearly everything. `⌘P` goes to a file by its name, or by some of its letters. Pin the repositories you use most with `⌘D`.
`/` searches a repository's code when you press Return: GitHub looks through the default branch only, ten times a minute at most.
The same commands are in the menu bar, under Go, Pull Request and Repository. Typing `@` in a comment suggests names.

`⌘,` opens the settings: where the app starts, light or dark colors or the Mac's own, notifications, how often the sidebar refreshes, the file tree, the code's text size, how pull requests open and merge, which sidebar sections and tabs show and in what order, and
whether it tells you about new versions, and the cache, which it can also show in the Finder or clear.

## Run it

You need [mise](https://mise.jdx.dev), which installs Blood, and the [GitHub CLI](https://cli.github.com), signed in with `gh auth login`.
`gh` owns your sign-in and makes every change on GitHub. To read faster, the app asks it for your token, keeps
that in memory only, and sends it to GitHub alone. When `gh` is missing or signed out,
the app says what to run, and carries on once it works.

```sh
mise install        # once, gets Blood
mise run package    # builds build/Oxblood.app
mise run install    # also copies it to /Applications
```

This build is signed for your Mac only. To share the app, see [Release it](#release-it).

## Keys

These are the defaults. Settings › Shortcuts changes them, one by one, and puts one or all of them back. Esc, Return, Space
and the keys for editing text stay as they are.

Everywhere:

| Key | Does |
|---|---|
| `⌘K` | Find a command, pull request or file |
| `⌘P` | Go to a file of the repository or pull request |
| `⌘F` | Find text in the open diff, file or log. Anywhere else, search pull requests. |
| `⌘G` / `⇧⌘G` | Next or previous one found. In a diff it goes on in the other files. |
| `⇧⌘F` | Search pull requests while a diff, file or log is open |
| Drag over code, a log, a description or a comment | Select text. `⌘C` copies it and `⌘A` selects all. Double-click picks a word, and in a description or comment a triple-click picks the paragraph. |
| `⌘[` / `⌘]` | Back or forward |
| `⌘0` | All repositories, like the house button in the title bar |
| `⌘B` | Show or hide the sidebar |
| Drag the sidebar's edge | Resize it. Double-click for the usual width. |
| Rest the pointer on a button | See what it does, and its shortcut |
| `⌘,` | Settings. `Esc` goes back. |
| `⌘O` | Open the page on GitHub |
| `⇧⌘U` | Check for an update. With one showing, download it or restart into it. |
| `⌘R` | Reload |
| `⇧⌘C` | Copy the page's link |
| Right-click or Control-click | Open the menu for what's under the pointer |

In a repository or a run:

| Key | Does |
|---|---|
| `⌘1` to `⌘6` | The repository's tabs, in your order |
| `⌘D` | Pin or unpin the repository |
| `T` | Go to a file, like `⌘P` |
| `/` | Search the code of the repository |
| `⇧⌘E` | Show or hide the file tree beside a file |
| `C` | Start a new pull request, from Pull requests |
| `A` / `L` | List one author's pull requests, or those with a label |
| `H` | Show the open file's history |
| `A` | Show or hide who last changed each line of the file |
| `X` | Compare branches or tags, from Code or Commits |
| `Esc` | Close the file or commit |
| `B` | Switch branch or tag |
| `⇧⌘P` | Copy the path |
| `W` | Show one workflow |
| `E` | Go to the first error in a log |
| `N` | Tell me when the run ends, or don't |

In a commit:

| Key | Does |
|---|---|
| `J` / `K` | Next or previous file |
| `C` | Browse the code at this commit |
| `[` | Go to the parent commit |

In a comparison:

| Key | Does |
|---|---|
| `B` / `C` | Pick the branch, tag or commit on the left or right |
| `X` | Swap the two |
| `N` | Show the commits or the changed files |
| `J` / `K` | Next or previous file |
| `P` | Create a pull request from it, or open the one it has |
| `Esc` | Close the comparison, back to the page you opened it from |

In a pull request:

| Key | Does |
|---|---|
| Click a line, or drag over line numbers | Comment on them. Shift-click extends the range. |
| `J` / `K` | Next or previous file |
| `V` | Mark the file viewed and go to the next one |
| `[` / `]` | The pull request below or above in the stack |
| `Space` / `Shift Space` | Page down or up in the diff |
| `R` | Finish your review |
| `M` | Merge |
| `S` | Change the status: open, draft or closed |
| `⌘↩` | Add the comment, submit the review, or merge |
| `Esc` | Close the comment box or panel |
| `D` | Show diffs side by side or in one column, also in a commit |
| `W` | Hide or show whitespace changes, also in a commit |
| `F` | Show the whole file, or only the changes, also in a commit |
| `⌘G` | Suggest a change, while writing a comment on new lines |
| `N` | Show only what's new since your review, or all changes |
| `C` | Write a comment on the whole pull request |
| `E` / `⇧E` | Edit the description or the title |
| `U` / `⇧U` | Go to the next or previous open conversation |
| `L` / `⇧A` | Set labels, or who it's assigned to |
| `⇧⌘A` | Attach images or videos, while writing. `⌘V` pastes them, and dropping them works too. |
| `A` | Ask someone to review |
| `⌘1` / `⌘2` / `⌘3` | Overview, Files or Commits |
| `⇧⌘M` | Copy the link as Markdown |
| `⇧⌘B` | Copy the branch name |
| `⇧⌘P` | Copy the file's path |

The search field finds pull requests by words or GitHub search terms. `owner/repo`, `owner/repo#12` or a
GitHub link opens that page.

## Work on it

```sh
mise run app:dev                  # builds and opens the app; add owner/repo#12 to open a page
mise run verify                   # check, test and lint
mise run test -k tags             # only the tests with that in their name
mise run shots 'owner/repo#12'    # draws the main screens to PNG files, sends nothing
mise run shots owner/repo         # the same for a repository's pages; add light for light colors
```

One of the tests is a user who does random things on a GitHub that answers with random texts. After a larger change, try more of them:
`mise run test -k monkey --release --seeds 0:300`.

`mise tasks` lists them all.

`state.blood` holds the state, `msg.blood` lists everything that can happen, `change.blood` is the pure `update`,
and `answers.blood` takes in what GitHub answers. `sizes.blood` knows how big everything is, `drafts.blood` holds the
comments you're writing, `merge.blood` says what a pull request allows, and `tidy.blood` cleans GitHub's text up.
`commands.blood` lists every
command once, for the shortcuts, the picker and the menus; `view.blood`, `diff_view.blood`, `editor.blood`
and `look.blood` draw it; `prose.blood` wraps text that has inline code;
`gh.blood` builds and runs the `gh` commands, `direct.blood` sends the reads among them straight to GitHub, and `main.blood` connects them.

`place.blood` names every page and reads links. `pages.blood` holds the repository and run pages,
`load.blood` asks for what they need, `visit.blood` goes from one to the next,
`page_view.blood` draws them and `page_commands.blood` lists their commands. `doc.blood` lays out files and
logs, `tree.blood` works out the file tree and `code_view.blood` draws the Code tab,
`overview.blood` the Overview. `commits.blood` holds the history and the commit page, and `commit_view.blood` draws them. `bar_view.blood` draws the title bar,
`since.blood` holds a pull request's commits and what's new since your review, and `people.blood` its reviewers.
`find.blood` finds and selects text in diffs, files and logs.
`compare.blood` compares two branches or tags, and `blame.blood` shows who last changed each line.
`grow.blood` shows the lines around a change, and `sift.blood` filters a repository's pull requests.
`keep.blood` keeps what you're writing when the app quits.
`emoji.blood` holds GitHub's emoji names, written by `gh api emojis | python3 -I scripts/emoji.py`.
`split.blood` holds side-by-side diffs, hidden whitespace and suggested changes.
`attach.blood` uploads what you attach and keeps its place in the text.
`rest.blood` loads what doesn't fit GitHub's first answer. `said.blood` edits, deletes and reacts to comments, `land.blood`
updates, words and cleans up a merge, `meta.blood` holds labels and assignees, and `create.blood` makes pull requests.
`hints.blood` shows checks' messages in the diff and `images.blood` changed images.
`lay.blood` works out where each line of Markdown goes, `pictures.blood` its pictures, and `mark.blood` selects text in it.
`keys.blood` lists every shortcut that can be changed, and draws the page that does it.
`dig.blood` searches code, `names.blood` suggests names after an `@`, and `menus.blood` sorts the commands into the menu bar.
`news.blood` and `stir.blood` decide what's worth a notification, and `mac/oxblood_mac.m` shows it. That file also fills the menu bar.
`toast.blood` draws the notices in the corner: `State.tell` shows one, and `State.update_toast` says what an update's shows.
`crash.blood` finds what closed the app in `~/Library/Logs/Oxblood/last.log`, and offers it at the next start. It stays on your Mac.
`theme.blood` holds the colors: each is written as its dark one, and `rgb(v, …)` turns it light when needed.
`tip.blood` the labels on buttons, `side_view.blood` the sidebar and `settings_view.blood` the settings, which
`settings.blood` holds.
`account.blood` helps with signing in. `updates.blood` shows how an update goes, and
[blood-updater](https://github.com/eliottwantz/blood-updater) does it: it looks for one, checks its signatures, puts it in
place once the app quits, and brings the old version back, with your settings and drafts, if the new one doesn't open.
`app:dev` can't update itself. `scripts/updater.sh` gets the release command from the commit that `package.lock` names.
`cache.blood` keeps answers and avatars in `~/Library/Caches/Oxblood`, for a month and up to 300 MB. It's safe to
delete. What a commit holds never changes, so files, folders and commit diffs aren't asked for again while they're kept.
`sight.blood` keeps long pages fast: only what's near the visible part is drawn. A list in a page that scrolls goes
through `rows`, and Markdown does by itself.

`icons.blood` is written by `scripts/icons.py` from a checkout of
[Pierre's icons](https://github.com/pierrecomputer/vscode-icons).

## Release it

`scripts/release.sh` makes a DMG that opens on any Apple silicon Mac with macOS 15 or later. It runs the
checks, then builds, signs and notarizes it. Intel Macs aren't supported.

Once per Mac, with a paid Apple Developer account:

1. Put the team's **Developer ID Application** certificate and its private key in your keychain, from a `.p12`.
2. Save a login for Apple's notary service, using an [app-specific password](https://support.apple.com/102654):
   `xcrun notarytool store-credentials notary-profile`
3. Get what signs updates: `mise use -g packslip zstd`, and Sealwax, which asks you on your iPhone or Mac
   before it hands a key from 1Password to a command.

Updates are signed with a key of their own. Its public half is `assets/update-key.pub`, which is also in
`src/updates.blood`. The private half is in 1Password: the item "Oxblood update key" in the vault "Sealwax". Installed
copies only take what this key and the same Apple team signed, so losing either means that people have to download the
next version by hand. To use another item, set `OXBLOOD_KEY_REF` to its reference.

For each release, raise the version with `mise run bump patch` (or `minor`, `major`). It also has Claude Code draft the
version's notes in `CHANGELOG.md`, from the commits since the last release. Read and edit them, as people see them in the
update. To draft them again, delete that section and run `mise run notes`. Then commit, and push if you want the draft on
GitHub. Then run one of these:

```sh
mise run release:rehearse   # everything but Apple's part
mise run release            # builds build/release/Oxblood-VERSION.dmg
mise run release:draft      # also signs the update, and uploads both to a draft release on GitHub, for you to publish
```

Sealwax asks for the update key near the end of `release:draft`, and waits an hour. If you miss it, `mise run release:sign`
does only that part again.

The draft has the DMG for new people, the packed app and patches from the last three versions for those who have it, and
`packslip.sigstore.json`, which tells them about the version. They see it once you publish the release, as long as it's
the latest one. The signature also goes to a public log, for good, with the name of this repository.

People who use the app need `gh`, signed in.

## Limits

- No issues, notifications inbox, search across repositories or profiles. `⌘O` opens the page on GitHub.
- GitHub sends a job's log only once the job ends.
- github.com only.
- A suggested change can be read and written, but not applied: GitHub's API has no way to.
- Attachments need write access to the repository, and only images (up to 10 MB) and videos (up to 100 MB) work.
  That's GitHub's rule for `gh`. An uploaded file stays on GitHub even if you don't send the comment.
- GitHub sends no full diff past 20,000 lines or 300 files, so a large file in a pull request that size
  can't be loaded.
- Merging can't bypass branch rules or wait for checks.
- Selecting text stays within one description or comment, and doesn't scroll the page along.
- VoiceOver doesn't see the comment boxes as text fields. Blood's UI package has no way to say so yet.

## Credits

Updates are installed by [blood-updater](https://github.com/eliottwantz/blood-updater), under the MIT License. Its signature checker has
Rust libraries by others, whose licenses are in the app.

The file icons are [Pierre's](https://github.com/pierrecomputer/vscode-icons), under the [MIT License](assets/pierre-icons/LICENSE.md).

## License

[MIT](LICENSE)
