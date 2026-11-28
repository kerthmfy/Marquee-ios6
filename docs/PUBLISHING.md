# Publishing to Cydia

How a build of this app (or any future app or tweak) gets from this folder onto
the Cydia source at <https://kerthmfy.github.io/repo/>.

## The two repositories

| Repository | What lives there | Who writes it |
| --- | --- | --- |
| `kerthmfy/Marquee-ios6` (this one) | Source, `control`, tests, `tools/publish-cydia.sh` | You, by hand |
| `kerthmfy/repo` | `docs/debs/*.deb`, `docs/Packages`, the generated website, `data/packages.json` | `publish-cydia.sh` |

Cydia on the device points at the second one. GitHub Pages serves it, so
whatever is on `main` of `kerthmfy/repo` is what Cydia downloads.

## One-time setup

```sh
# Put both checkouts side by side; the publisher defaults to ../repo.
git clone https://github.com/kerthmfy/Marquee-ios6.git
git clone https://github.com/kerthmfy/repo.git

# On the device: Cydia -> Sources -> Edit -> Add
#   https://kerthmfy.github.io/repo/
```

The publisher needs push access to `kerthmfy/repo` (an HTTPS token or an SSH
key). Nothing else — no Cydia account, no signing service.

## Release checklist

### 1. Bump the version — two places, both required

```
control                          Version: 1.0.3
Marquee/Resources/Info.plist     CFBundleShortVersionString  1.0.3
                                 CFBundleVersion             5      # build, +1 every time
```

`control` is what Cydia compares. `CFBundleVersion` is what SpringBoard uses
for its icon cache, so it has to move too or the home screen keeps the old art.

### 2. Build

```sh
export THEOS=$HOME/theos
make package FINALPACKAGE=1
# -> packages/com.kerthmfy.marquee.app_1.0.3_iphoneos-arm.deb
```

### 3. Test

```sh
./tests/run_tests.sh
```

The last script it runs is the publisher test, which needs a distribution
checkout. Without one it fails with `distribution repo not found`:

```sh
KMY_REPO=../repo ./tests/run_tests.sh
```

### 4. Install on a real device first

```sh
scp packages/*_1.0.3_*.deb root@<device>:/tmp/marquee.deb
ssh root@<device> "dpkg -i /tmp/marquee.deb; killall -9 Marquee; sblaunch com.marquee.app"
```

If the icon changed, also clear SpringBoard's cache:

```sh
ssh root@<device> "rm -f /var/mobile/Library/Caches/com.apple.IconsCache/com.marquee.app*; killall -9 SpringBoard"
```

### 5. Commit and push the app repo

```sh
git add -A
git commit -m "feat(ui): what changed and why"
git push origin main
```

The publisher never commits this repository, so do it yourself.

### 6. Publish

```sh
./tools/publish-cydia.sh --no-push   # build + stage everything locally, then stop
./tools/publish-cydia.sh --push      # do it for real
```

`--no-push` lets you inspect `../repo` with `git -C ../repo diff` before it goes
live. What `--push` does:

1. rebuilds the `.deb` and checks `control`;
2. copies the deb into `../repo/docs/debs/`;
3. copies the icon and the screenshots named in `tools/publish.conf`;
4. runs `../repo/tools/update_repo.sh`, which regenerates `docs/Packages` and
   the website, commits with the message `publish: <slug> <version>` and pushes.

### 7. Verify

```sh
gh api repos/kerthmfy/repo/pages/builds/latest --jq .status   # wait for "built"
git -C ../repo show HEAD:docs/Packages | grep -A2 "^Package: com.kerthmfy.marquee.app"
```

Then on the device: Cydia → Sources → pull down to refresh. The package shows
the new version. If it does not, the Pages build is usually still running.

## Rules the publisher enforces

- **The manifest entry must already exist.** `data/packages.json` in the repo
  must contain a package whose `package` id matches `control`, whose `slug`
  matches `REPO_SLUG` in `tools/publish.conf`, and whose `screenshots` paths
  match the files it is about to copy. It refuses to guess.
- **Every image in `screenshots/` is published.** Step 3 copies the whole
  folder, not just the files the manifest names, so delete stale captures
  before publishing — one-offs, experiment shots and duplicate exports sneak
  back onto the site otherwise. Keep only the files that `screenshots` in
  `data/packages.json` lists.
- **One `.deb` per package.** `update_repo.sh` fails if `docs/debs` holds two
  versions of the same package, and the publisher deletes the previous deb when
  it imports a new one — that is why only the current version is downloadable.
- **Versions must increase.** An equal or lower `Version` is refused; `--replace`
  overwrites deliberately.
- **The repo checkout must be clean and on a branch.** Dirty files abort the run
  before anything is touched, and a failed publish resets the checkout to where
  it started.

## Adding a new app or tweak to the same repo

1. Write the package's `control`:

   ```
   Package: com.kerthmfy.mything
   Name: My Thing
   Version: 1.0
   Architecture: iphoneos-arm
   Description: One line Cydia shows.
   Maintainer: kerthmfy
   Author: kerthmfy
   Section: Tweaks            # or Entertainment, Utilities, ...
   Depends: firmware (>= 6.0), mobilesubstrate   # tweaks only
   ```

   Tweaks install their dylib/plist into
   `/Library/MobileSubstrate/DynamicLibraries`; apps into `/Applications`.

2. Copy `tools/publish.conf.example` to `tools/publish.conf` in that project and
   set `REPO_SLUG`, `REPO_ICON_SOURCE` and `REPO_SCREENSHOTS_SOURCE`.

3. Add the manifest entry to `kerthmfy/repo/data/packages.json` — this is the one
   step that is still manual:

   ```json
   {
     "slug": "mything",
     "package": "com.kerthmfy.mything",
     "tag": "Short category label",
     "description": ["First paragraph.", "Second paragraph."],
     "minimum_os": "6.0",
     "icon": "assets/icons/mything.png",
     "screenshots": ["assets/screenshots/mything/shot1.png"],
     "source": "https://github.com/kerthmfy/MyThing",
     "changelog": ["1.0 — First release."],
     "featured": false
   }
   ```

   Commit that to `kerthmfy/repo` first, then run `./tools/publish-cydia.sh --push`
   from the new project. The icon and screenshots are copied for you; the paths
   in the entry must match the names in your project's screenshots folder.

4. Add a changelog line for every release you publish.

## Troubleshooting

| Symptom | Cause |
| --- | --- |
| `repo checkout not found` | No `../repo`; clone it there or set `REPO_DIR=/path/to/repo`. |
| `add a manifest entry for ...` | The package is not in `data/packages.json` yet. |
| `REPO_SLUG is ... but the manifest slug ...` | `tools/publish.conf` and the manifest disagree. |
| `bump Version in control, or pass --replace` | That version is already published. |
| Cydia still shows the old version | Pages is still building, or sources were not refreshed. |
| Old icon on the home screen | Clear `com.apple.IconsCache` and respring. |

## Rolling back

The website is just a git repo, so undo a bad publish by reverting it:

```sh
git -C ../repo revert <sha>
git -C ../repo push
```

The deb stays in `docs/debs`; delete the manifest entry to hide a package from
the site and the Cydia index entirely.
