# Changelog

## 0.7.0 - 2027-01-02

- Swipe with two fingers on the trackpad to go back and forward. An arrow follows your fingers and turns red once letting go changes the page. It follows **Swipe between pages** in System Settings.
- The sidebar and the page meet in a straight line, without round corners or a gap, and the sidebar has red artwork at the top.
- The title bar is simpler: the sidebar's button, the app's name, then back and forward. Click the name to go to all repositories. The commands are still on `⌘K`, with **Refresh the sidebar** among them, and the settings on `⌘,`.
- Fixed: the pointer now changes shape over the sidebar's edge, where you can drag it.

## 0.6.0 - 2027-01-01

**Install this version by hand.** Oxblood 0.5.4 and older can't update to it. Download the DMG below and replace the app in Applications. Your settings and drafts stay. From then on, Oxblood updates itself.

- Updates now come with [Sparkle](https://sparkle-project.org), which many Mac apps use. It shows what's new in a window, and you choose to install the update, skip that version or be reminded later.
- An update you've started waits for you to finish or cancel what you're writing before it restarts Oxblood.

## 0.5.4 - 2027-01-01

- Updates have a window of their own, as in other Mac apps. It shows what's new, and you choose to install the update, skip that version or be reminded later.
- Open that window from the settings, or with **Check for a new version** in `⌘K`.

## 0.5.3 - 2027-01-01

- Built with Blood 0.0.30. Everything works as before.

## 0.5.2 - 2026-12-31

- Scrolling with a mouse wheel glides instead of jumping.
- Built with Blood 0.0.29.

## 0.5.1 - 2026-12-31

- Commits show the avatars and names of everyone who made them, co-authors too, in every list of commits and on the last commit of a repository.
- A release shows its author's avatar.
- A diff in two columns joins each change on the left to its place on the right. A map beside it shows where the changes are in the whole file, and a click on it goes there.
- The list of changed files shows how many lines were added and removed in each.
- Oxblood now shares its buttons, switches, tabs and lists with Ukemi, so the two look alike.

## 0.5.0 - 2026-12-30

- See the artifacts of a pull request, such as reports from a coding agent, in their own **Artifacts** tab (`⌘4`). It's there when the pull request has some.
- A Markdown artifact shows as a page. An HTML one runs in the app, with its code a click away. To see the code first, turn off **Preview HTML artifacts right away** in the settings. Links to GitHub in it open in the app too.
- Choose an older version of an artifact, go to the commit it was made for, or copy its text. Links to artifacts on GitHub open in the app too.
- A link to the files, commits or one commit of a pull request leads right there, also from another tab of the same pull request.
- Stop the download of an update from the settings too, or with its command in `⌘K`.
- Fixed: scrolling to another part of a pull request could leave text blank until you clicked.

## 0.4.0 - 2026-12-30

- Click an image in a description, comment, README or release note to see it over the whole window, on black, instead of in the browser.
- Zoom into it with a pinch, the mouse wheel, `+` and `-` or a double-click, and drag to move around. Large images show in full detail. `Esc` closes it.

## 0.3.7 - 2026-12-30

- Publish a draft release you wrote, from **Releases & tags**. You choose whether it becomes the latest one.

## 0.3.6 - 2026-12-30

- Private repositories have a lock in the sidebar too, as in the list of repositories.

## 0.3.5 - 2026-12-30

- **Clone** can copy a `jj git clone` command too.
- The cursor in a text field is as tall as its text.
- Built with Blood 0.0.27. This update is a larger download than usual because of it.

## 0.3.4 - 2026-12-29

- Fixed: a review comment on several lines that starts on a deleted line and ends on an added one could close the app.
- Fixed: clicking a line of a diff just as it disappeared could close the app.

## 0.3.3 - 2026-12-29

- If Oxblood closes unexpectedly, it tells you at the next start, with a button that copies what went wrong. The details stay on your Mac, in `~/Library/Logs/Oxblood/crash.log`.

## 0.3.2 - 2026-12-29

- Fixed: when Oxblood started on a page, a long path or piece of code in its text could miss a few letters at the end of a line.
- Built with Blood 0.0.26 and version 0.3.0 of its updater.

## 0.3.1 - 2026-12-29

- Fixed: a commit by someone without a GitHub account, whose name starts with a letter like É, closed the app.
- Fixed: opening the notes of 0.3.0 in Oxblood 0.2.0 or older closed the app.

## 0.3.0 - 2026-12-29

- Fixed: a description or comment with a hidden HTML comment and an emoji or accented letter could close the app.
- Fixed: `⇧E`, `⇧U` and `⇧A` did nothing.
- Change any shortcut in Settings › Shortcuts, and put one or all of them back.
- Search a repository's code with `/`. A result opens at its line.
- Typing `@` in a comment suggests names.
- Notifications for reviews of and comments on your pull requests, for replies to you, and for your checks that fail. Each has a switch in the settings.
- The Dock icon shows how many pull requests wait for your review.
- Each word that changed in a line is marked by itself.
- Notices and updates show as toasts in the bottom right corner. An update can wait a day, or be skipped.
- `⇧⌘U` checks for an update, then installs the one that shows.
- The menu bar has Go, Pull Request and Repository menus, Settings, About Oxblood and Check for Updates.

## 0.2.0 - 2026-12-29

- Quitting, an update or a crash no longer loses what you're writing: it's there when you come back.
- Show the lines around a change with the arrows in a diff, or the whole file with `F`.
- Filter a repository's pull requests by author, label or words.
- Comment on merged and closed pull requests.
- Drag the sidebar's edge to resize it. The page is a rounded card beside it, with fewer lines.
- `⌘P` finds files in very large repositories, and says when GitHub lists only part of them.
- A comparison GitHub cuts at 300 files says so.
- Descriptions and comments show slanted text, underlined headings, reference links and `:emoji:` names, and numbered lists are indented.
- Titles show code as code.
- An error message no longer follows you to other pages.

## 0.1.0 - 2026-12-29

The first release of Oxblood, a native Mac app for GitHub.

- Review pull requests: read diffs, comment on lines, suggest changes, reply, and send it all as one review.
- See checks, change the status and merge, also for stacked pull requests.
- Browse repositories: READMEs, code, history, blame, and comparisons of branches or tags.
- Follow Actions runs and read their logs, starting at the error.
- Read releases and tags.
- Get new versions from inside the app.

It needs an Apple silicon Mac with macOS 15 or later, and GitHub's `gh` command, signed in.
