# Oxblood

A native macOS app for GitHub, written in [Blood](https://github.com/anomalyco/blood).

![A commit of Oxblood, open in Oxblood](assets/screenshot.png)

Review pull requests, browse repositories, follow Actions and read releases, without a browser. The sidebar shows the
pull requests that wait for you, and nearly everything has a keyboard shortcut. Press `⌘K` to find any command.

## Install

Download the DMG from the [latest release](https://github.com/eliottwantz/Oxblood/releases/latest). The app updates
itself from then on.

You need a Mac with Apple silicon and macOS 15 or later, and the [GitHub CLI](https://cli.github.com), signed in with
`gh auth login`.

## Build it yourself

With [mise](https://mise.jdx.dev):

```sh
mise install        # gets Blood
mise run install    # builds the app and copies it to /Applications
```

## Credits

The file icons are [Pierre's](https://github.com/pierrecomputer/vscode-icons).

## License

[MIT](LICENSE)
