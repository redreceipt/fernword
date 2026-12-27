# Fernword

A calm word game, made for iPad. Swipe letters to fill in the crossword. No ads, coins, accounts, or tracking.

**Play:** https://fernword.vercel.app

For full screen on iPad, open it in Safari and choose Share → Add to Home Screen.

- 1,000 levels, from three letters to seven
- Free, unlimited hints
- Opens on your current level and moves on when you finish it
- Works offline after the first visit; progress stays on your device

## Develop

Plain HTML, CSS, and JavaScript with no build step. Pushing to `main` deploys to Vercel.

```sh
npx serve public
node --test
```

To regenerate the levels, download [SCOWL](http://wordlist.aspell.net) and run:

```sh
python3 tools/generate_levels.py path/to/scowl-2020.12.07/final public/levels.json
```

## License

Code is [MIT](LICENSE). Words come from SCOWL under [its own license](public/SCOWL-LICENSE.txt).
