# Beets import example

**Use disposable copies for the first import.** This configuration moves source
files, rewrites tags, and organizes artwork and sidecars. When pruning a
source directory, Beets may **delete files matching `clutter`**, including
cue sheets, playlists, cover art and proof files. It also runs inline
Python for path formatting. Review the rules before using a real library.

Copy the YAML and text files together into a fresh directory mounted at
`/config`. Mount a writable destination at `/library` and a separate test
source at `/incoming`. Keep the database, logs, provider settings and tokens
in your local configuration directory. Run these commands inside the container.

```sh
beet version
beet import /incoming/album
```

Check the plugins listed by `beet version`, including `nohirescd`. The
standard import prompts for a choice. The default library is Music. To
select another category, use e.g. `beet import --set library=Comedy /incoming/album`.
The optional [wrapper](beet.sh) also supplies Music when no library is specified.

## Choose an import profile

Each overlay includes [config.yaml](config.yaml), which loads the artist
capitalization rules from [titlecase.yaml](titlecase.yaml). Choose **one**
command for a given import.

| Command | Behavior |
| --- | --- |
| `beet --config=/config/config-sabnzbd.yml import /incoming/album` | Quietly skip duplicates and uncertain matches. |
| `beet --config=/config/config-tidarr.yaml import /incoming/album` | Same quiet policy, with digital release matching and synced LRCLIB lyrics. |
| `beet --config=/config/config-tidarr-manual.yaml import /incoming/album` | Digital release matching with explicit choices and a verbose duplicate prompt. |

Both Tidarr profiles prefer US, then worldwide releases. They filter out
formats such as vinyl and video, then set the retained tracks and album to
Digital Media. Their replacement list overrides the base replacement list.

## Local settings

* Set up account-backed providers before using them. Configure Beatport and
  TIDAL locally or disable their plugins and dependent sources. The base
  lyrics source uses `tidalv1`. The optional Google fallback needs local
  credentials. Keep credentials out of this repository.
* Discogs and the Last.fm and Fanart.tv artwork sources are commented out.
  Add your own `discogs.user_token`, `fetchart.lastfm_key` or
  `fetchart.fanarttv_key` before uncommenting the corresponding entry.
* LastGenre uses the lowercase [genre tree](genre-tree.yml) for depth
  ranking and the [allowlist](genre-whitelist.txt) for eligible tags. The
  tree can contain branches that are excluded by the allowlist.
