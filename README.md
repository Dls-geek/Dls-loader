# Dls-loader

## Build Dls-loader.ipa for free without a Mac (using GitHub)

You do not need a Mac or a paid Apple Developer account. GitHub includes free cloud Mac builders that compile this source into `Dls-loader.ipa` for you.

### Steps (works from Windows, Linux, Android, or iPhone browser)

1. Sign in to [github.com](https://github.com) and create a **New repository** (choose **Public** for unlimited free Mac build minutes, or **Private** for free monthly minutes). Check **Add a README file**, then click **Create repository**.
2. Open your new repository, click the green **`<> Code`** button → **Codespaces** tab → **Create codespace on main**.
3. Wait for the browser workspace to load, then drag and drop `Dls-loader-source_v2.zip` into the file explorer on the left.
4. In the terminal at the bottom of the page, run:
   ```bash
   unzip -o Dls-loader-source_v2.zip
   cp -a Dls-loader/. .
   rm -rf Dls-loader Dls-loader-source_v2.zip
   git add -A
   git commit -m "Add Dls-loader source"
   git push
   ```
5. Go back to your repository on GitHub and open the **Actions** tab.
6. Wait ~10–15 minutes for **Build Dls-loader IPA** to finish with a green checkmark, click the completed run, and download **`Dls-loader.ipa`** under **Artifacts**.
7. Install `Dls-loader.ipa` on your iPhone using AltServer (Windows), Sideloadly (Windows), or SideStore.

## Credits

Created by **banglar@pirate** — all credit to banglar@pirate.

GitHub: https://github.com/Dls-geek/Dls-loader
