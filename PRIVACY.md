# Privacy

## The website

The website at https://deovandski.github.io/gassy-donkey/ has no cookies, no analytics and no ads. Everything on it runs in your browser; nothing you type is sent anywhere. The site is hosted on GitHub Pages, so [GitHub](https://docs.github.com/site-policy/privacy-policies/github-general-privacy-statement) sees your IP address when it sends you the page.

The Settings menu (the gear, top right) saves your Language and Text size choices in your browser's local storage, under the key `gassy-donkey-site`, so they are remembered next time. They never leave your device; clearing the site's data removes them.

**Offline copies.** So the site opens without a connection, a service worker saves copies of the home page and of every page you open, with their styles, scripts and fonts, in your browser's Cache Storage. Images and anything from other websites are never saved. The copies stay on your device and are never sent anywhere; clearing the site's data removes them.

**Master reset.** Settings › **Master reset** removes everything above from the browser at once: your settings and the website's offline copies. It asks first. Your progress in the game stays: Settings › Reset all progress in the game removes that. It touches nothing that Deovandski's other websites saved, and nothing is sent anywhere.

**Stats for nerds.** The debug page (Settings › DEBUG, `/debug/`) shows what your browser tells the page about itself: browser and device, screen, storage use, connection, page timings. It reads this only to show it to you on that page. Nothing is saved and nothing is sent anywhere; the page only asks this website for its build file (`stats.json`) and times three small requests to it.

The website is also offered in other languages. Those versions were translated ahead of time by AI (Claude) from the English original and say so in a banner at the top.

## The game (in the browser, installed from the browser, or on Android)

- **Your progress** (XP, level, stats, which stages you finished and your best runs, achievements and their dates, lifetime counters such as farts and metres run) and **your settings** (music and sound volume, touch buttons on or off, language) are saved on your device: in the browser's storage (IndexedDB) for the web version, in the app's private storage on Android. Nothing is sent anywhere. Settings › Reset all progress wipes it, and so does clearing the site's data or uninstalling the app.
- **Language.** When the language is set to Automatic, the web game reads this website's Language setting (the `lang` value under `gassy-donkey-site` in this browser's local storage) and your browser's languages; on Android it reads the phone's language. It only reads them; nothing is saved or sent because of it.
- **Offline copies.** The game's own service worker saves the game's files (about 45 MB) in your browser's Cache Storage, so it can start with no connection after the first visit. They stay on your device.
- No accounts, no ads, no analytics, no in-app purchases, no network requests from the game. The Credits screen has buttons that open links (Amazon, the series' website, the source code) in your browser only when you press them.

Questions: open an [issue](https://github.com/Deovandski/gassy-donkey/issues).

Copyright (c) 2026, Deovandski Skibinski Junior.
