# Fernword

A calm word game for iPad. Swipe letters to fill in the crossword. No ads, coins, accounts, tracking, or network.

- 1,000 levels, from three letters to seven
- Free, unlimited hints
- Opens on your current level and moves on when you finish it
- Portrait, landscape, and VoiceOver

## Build

Built with Xcode 27 and [XcodeGen](https://github.com/yonaskolb/XcodeGen).

```sh
xcodegen
open Fernword.xcodeproj
```

To run it on your own iPad, set `DEVELOPMENT_TEAM` and the bundle ID in `project.yml`.

## Regenerate

```sh
python3 tools/generate_levels.py path/to/scowl-2020.12.07/final Fernword/Resources/levels.json
swift tools/make_icon.swift Fernword/Assets.xcassets/AppIcon.appiconset/icon.png
```

## Release

Raise `CURRENT_PROJECT_VERSION` in `project.yml`, then:

```sh
xcodegen
xcodebuild archive -scheme Fernword -destination 'generic/platform=iOS' -archivePath build/Fernword.xcarchive -allowProvisioningUpdates
xcodebuild -exportArchive -archivePath build/Fernword.xcarchive -exportOptionsPlist ExportOptions.plist -allowProvisioningUpdates
```

## License

Code is [MIT](LICENSE). Words come from [SCOWL](http://wordlist.aspell.net) under [its own license](Fernword/Resources/SCOWL-LICENSE.txt).
