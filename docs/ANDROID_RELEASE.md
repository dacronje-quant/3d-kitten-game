# Android builds: GitHub Actions → Releases → Galaxy Tab S9

Every time you push a version tag (or press **Run workflow**), GitHub builds a signed
`whisker-isles.apk` and attaches it to the repo's **Releases** page. On the tablet you
open that page in Chrome and tap the APK.

| File | What it does |
|---|---|
| [`export_presets.cfg`](../export_presets.cfg) | Godot "Android" preset: arm64-v8a only, standard APK (no Gradle), package `com.dacronje.whiskerisles`, immersive full-screen |
| [`.github/workflows/build-android.yml`](../.github/workflows/build-android.yml) | Downloads Godot 4.7.2-stable + Android templates, imports, exports, signs, publishes |
| [`tools/android/create_keystore.ps1`](../tools/android/create_keystore.ps1) | One-time: creates the signing key and uploads it as GitHub secrets |

## One-time setup

### 1. Create the signing key + GitHub secrets

In PowerShell, from the project folder:

```powershell
powershell -ExecutionPolicy Bypass -File tools\android\create_keystore.ps1
```

The script will:

1. Offer to install **Java JDK 17** with winget if `keytool` is missing.
2. Create `Documents\WhiskerIsles-Signing\` (outside the repo) containing the keystore,
   a base64 copy, and `KEEP-SAFE.txt` with the alias + random password.
3. Ask whether to upload the three secrets to `dacronje-quant/3d-kitten-game` using the
   GitHub CLI (already logged in on this PC).

> [!IMPORTANT]
> **Back up `Documents\WhiskerIsles-Signing\`** (USB stick or password manager).
> Every build must be signed with this key. If it's lost, the next APK won't install over
> the old one. You'd have to uninstall the game first, which deletes the save data.

To add the secrets by hand instead: **Repo → Settings → Secrets and variables → Actions →
New repository secret**:

| Secret | Value |
|---|---|
| `ANDROID_KEYSTORE_BASE64` | entire contents of `whisker-isles.keystore.b64` |
| `ANDROID_KEYSTORE_ALIAS` | `whiskerisles` |
| `ANDROID_KEYSTORE_PASSWORD` | password from `KEEP-SAFE.txt` |

### 2. Get the game onto GitHub (when you're ready)

The CI builds **only what is committed**. Before your first build:

- [ ] Commit every game file. `git status` must not show untracked game files
      (e.g. `world/school/`, `world/outfits/*.gdshader`, `world/outfits/outfit_mesh.gd`).
- [ ] Commit `export_presets.cfg`, `.github/workflows/build-android.yml`,
      `tools/android/`, `docs/ANDROID_RELEASE.md` and the `.gitignore` changes.
- [ ] Merge into **`main`** and push. GitHub only shows the **Run workflow** button for
      workflows on the default branch.

## Building

**Tagged release** (shown as the "Latest" release):

```powershell
git tag v0.1
git push origin v0.1
```

**Test build** (no tag): GitHub → **Actions** → **Build Android APK** → **Run workflow**
→ choose `release` (normal) or `debug` (extra logs via `adb logcat`). The APK goes to a
pre-release called **`latest-dev`**, which is replaced on every manual run.

The first build takes ~5–8 min (it downloads the 1.3 GB template pack and caches only the
Android parts). Later builds take ~2–3 min.

Each build gets a higher Android version code, from the workflow's run number, so it always installs as an
update. The version name is the tag (`v0.1` → `0.1`) or `dev-<run number>`.

## Installing on the Galaxy Tab S9

1. In Chrome on the tablet, open the Releases page, or bookmark one of these direct links:
   - Latest tagged release:
     https://github.com/dacronje-quant/3d-kitten-game/releases/latest/download/whisker-isles.apk
   - Latest test build:
     https://github.com/dacronje-quant/3d-kitten-game/releases/download/latest-dev/whisker-isles.apk
2. Tap the downloaded **whisker-isles.apk**.
3. First time only: allow **Chrome → Install unknown apps**.
4. If Play Protect warns "unknown developer" → **More details → Install anyway**.
5. Updates: repeat the steps. The new APK installs over the old one and keeps the save data.

> [!NOTE]
> The repo is **public**, so anyone can download the APKs from Releases. If you'd rather
> keep it private, make the repo private and sign in to GitHub in Chrome on the tablet.
> Downloads then still work, as long as you're logged in.

## Troubleshooting

| Symptom | Fix |
|---|---|
| Workflow fails at **Check signing secrets** | Run step 1, or check the secret names are spelled exactly as above |
| "App not installed" / "package conflicts" | The installed copy was signed with a different key (e.g. one exported from the editor on your PC). Uninstall it once, then install the CI build |
| Export step fails with a template/version error | `GODOT_VERSION` in the workflow must match the editor version exactly (currently `4.7.2`) |
| Missing assets or scripts in the game | A file isn't committed. Check `git status` |
| Need to change the package name | Edit `package/unique_name` in `export_presets.cfg`. Android treats it as a different app, so the old one has to be uninstalled |

To upgrade Godot later: change `GODOT_VERSION` in the workflow (the cache key updates
automatically) and open/save the project in the new editor version first.
