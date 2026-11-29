"""Generate peaceful looping island music for Whisker Isles via Google Lyria 3.5.

Run with uv (no global pip installs required):
  uv run --with "google-genai>=2.30.1" --with python-dotenv --with numpy --with soundfile --with miniaudio python tools/generate_music.py
  uv run --with "google-genai>=2.30.1" --with python-dotenv --with numpy --with soundfile --with miniaudio python tools/generate_music.py --only=home_meadow
  uv run --with "google-genai>=2.30.1" --with python-dotenv --with numpy --with soundfile --with miniaudio python tools/generate_music.py --reprocess-only
"""

from __future__ import annotations

import argparse
import base64
import json
import os
import sys
import time
from concurrent.futures import ThreadPoolExecutor, as_completed
from pathlib import Path

import miniaudio
import numpy as np
import soundfile as sf
from dotenv import dotenv_values
from google import genai

REPO_ROOT = Path(__file__).resolve().parent.parent
CATALOG_PATH = REPO_ROOT / "tools" / "music_tracks.json"
RAW_DIR = REPO_ROOT / "tools" / "music_raw"
OUT_DIR = REPO_ROOT / "world" / "audio" / "music"

FALLBACK_ENV_PATHS = [
    REPO_ROOT / ".env",
    Path(r"C:\Users\dacro\Documents\Apex-Velo-Lab\.env"),
    Path(r"C:\Users\dacro\Documents\crewai-projects\my_crew\.env"),
]

TARGET_RMS_DBFS = -16.0
MAX_PEAK_DBFS = -1.5
SILENCE_THRESHOLD = 10.0 ** (-45.0 / 20.0)  # ~0.0056


def discover_api_keys() -> list[tuple[str, str]]:
    """Return candidate (source_label, api_key) pairs without ever logging key values."""
    candidates: list[tuple[str, str]] = []
    seen: set[str] = set()

    env_val = os.environ.get("GEMINI_API_KEY", "").strip()
    if env_val:
        candidates.append(("env:GEMINI_API_KEY", env_val))
        seen.add(env_val)

    for p in FALLBACK_ENV_PATHS:
        if not p.is_file():
            continue
        vals = dotenv_values(p)
        key = (vals.get("GEMINI_API_KEY") or "").strip()
        if key and key not in seen:
            candidates.append((str(p), key))
            seen.add(key)

    return candidates


def is_auth_or_billing_error(exc: Exception) -> bool:
    msg = str(exc).lower()
    markers = (
        "401",
        "403",
        "429",
        "permission_denied",
        "unauthenticated",
        "api key",
        "billing",
        "quota",
        "resource_exhausted",
        "not found",
        "404",
    )
    return any(m in msg for m in markers)


def generate_raw_track(
    client: genai.Client,
    model: str,
    track: dict,
    raw_path: Path,
) -> str:
    """Call Lyria via Interactions API and save raw MP3 to raw_path. Returns any output_text."""
    prompt = track["prompt"]
    last_err: Exception | None = None
    for attempt in range(1, 4):
        try:
            interaction = client.interactions.create(
                model=model,
                input=prompt,
            )
            audio = getattr(interaction, "output_audio", None)
            if audio is None or not getattr(audio, "data", None):
                raise RuntimeError(f"No output_audio returned for {track['id']}")

            data = audio.data
            audio_bytes = base64.b64decode(data) if isinstance(data, str) else bytes(data)
            raw_path.parent.mkdir(parents=True, exist_ok=True)
            raw_path.write_bytes(audio_bytes)
            return (getattr(interaction, "output_text", None) or "").strip()
        except Exception as exc:
            last_err = exc
            if is_auth_or_billing_error(exc) or attempt == 3:
                raise
            wait_s = 2.0 * attempt
            print(f"  [{track['id']}] transient error (attempt {attempt}/3), retrying in {wait_s:.0f}s: {exc}")
            time.sleep(wait_s)
    assert last_err is not None
    raise last_err


def make_seamless_loop(
    raw_path: Path,
    out_path: Path,
    trim_start_s: float = 2.5,
    trim_end_s: float = 3.5,
    crossfade_s: float = 3.0,
) -> dict:
    """Trim silence/fades, apply equal-power wrap crossfade, normalize, and write OGG Vorbis."""
    decoded = miniaudio.decode_file(str(raw_path), output_format=miniaudio.SampleFormat.FLOAT32)
    sr = decoded.sample_rate
    audio = np.frombuffer(decoded.samples, dtype=np.float32).reshape(-1, decoded.nchannels).copy()
    if audio.shape[0] == 0:
        raise ValueError(f"Empty audio file: {raw_path}")

    # 1. Trim leading and trailing near-silence (below -45 dBFS).
    amp = np.max(np.abs(audio), axis=1)
    active = np.flatnonzero(amp >= SILENCE_THRESHOLD)
    if active.size > 0:
        audio = audio[active[0] : active[-1] + 1]

    total_s = audio.shape[0] / sr
    if total_s < 4.0:
        raise ValueError(f"Track {raw_path.name} too short after silence trim ({total_s:.2f}s)")

    # 2. Trim intro/outro fades (scale proportionally if clip is short).
    min_needed = trim_start_s + trim_end_s + 2.0 * crossfade_s + 2.0
    if total_s < min_needed:
        scale = max(0.15, (total_s - 2.0) / max(min_needed - 2.0, 1.0))
        trim_start_s *= scale
        trim_end_s *= scale
        crossfade_s = min(crossfade_s * scale, total_s * 0.2)

    s0 = int(round(trim_start_s * sr))
    s1 = audio.shape[0] - int(round(trim_end_s * sr))
    if s1 - s0 > int(round((2.0 * crossfade_s + 1.0) * sr)):
        audio = audio[s0:s1]

    # 3. Exact-continuation equal-power wrap crossfade.
    n_fade = int(round(crossfade_s * sr))
    n_fade = max(1, min(n_fade, audio.shape[0] // 3))
    t = np.linspace(0.0, 1.0, n_fade, endpoint=False, dtype=np.float32)[:, None]
    fade_out = np.cos(t * (np.pi * 0.5))
    fade_in = np.sin(t * (np.pi * 0.5))

    loop = audio[:-n_fade].copy()
    loop[:n_fade] = audio[-n_fade:] * fade_out + audio[:n_fade] * fade_in

    # 4. Loudness normalize to -16 dBFS RMS with peak cap at -1.5 dBFS.
    rms = float(np.sqrt(np.mean(loop ** 2)))
    if rms > 1e-6:
        target_rms = 10.0 ** (TARGET_RMS_DBFS / 20.0)
        loop *= target_rms / rms

    max_peak = 10.0 ** (MAX_PEAK_DBFS / 20.0)
    peak = float(np.max(np.abs(loop)))
    if peak > max_peak:
        loop *= max_peak / peak

    # 5. Export OGG Vorbis in chunks (avoids libsndfile Vorbis C stack overflow on large buffers).
    out_path.parent.mkdir(parents=True, exist_ok=True)
    chunk_frames = 65536
    with sf.SoundFile(
        str(out_path),
        mode="w",
        samplerate=sr,
        channels=loop.shape[1],
        format="OGG",
        subtype="VORBIS",
    ) as out_f:
        for pos in range(0, loop.shape[0], chunk_frames):
            out_f.write(loop[pos : pos + chunk_frames])

    final_rms_db = 20.0 * np.log10(max(float(np.sqrt(np.mean(loop ** 2))), 1e-9))
    seam_delta = float(np.max(np.abs(loop[0] - loop[-1])))
    return {
        "duration_s": loop.shape[0] / sr,
        "sample_rate": sr,
        "channels": loop.shape[1],
        "size_kb": out_path.stat().st_size / 1024.0,
        "rms_db": final_rms_db,
        "seam_delta": seam_delta,
    }


def process_one(
    track: dict,
    client: genai.Client | None,
    model: str,
    reprocess_only: bool,
    force: bool,
) -> dict:
    tid = track["id"]
    raw_path = RAW_DIR / f"{tid}.mp3"
    out_path = OUT_DIR / f"{tid}.ogg"

    if not reprocess_only and out_path.exists() and not force:
        info = sf.info(str(out_path))
        return {
            "id": tid,
            "status": "skipped",
            "duration_s": info.duration,
            "size_kb": out_path.stat().st_size / 1024.0,
            "rms_db": float("nan"),
            "seam_delta": float("nan"),
            "notes": "already exists (use --force to regenerate)",
        }

    notes = ""
    if not reprocess_only:
        assert client is not None
        t0 = time.time()
        print(f"[{tid}] generating via {model}...", flush=True)
        out_text = generate_raw_track(client, model, track, raw_path)
        elapsed = time.time() - t0
        if out_text:
            snippet = " ".join(out_text.split())[:140]
            notes = f"text: {snippet}"
        print(f"[{tid}] raw audio received in {elapsed:.1f}s -> post-processing loop...", flush=True)
    else:
        if not raw_path.exists():
            raise FileNotFoundError(f"Raw audio not found for --reprocess-only: {raw_path}")

    stats = make_seamless_loop(
        raw_path,
        out_path,
        trim_start_s=float(track.get("trim_start_s", 2.5)),
        trim_end_s=float(track.get("trim_end_s", 3.5)),
        crossfade_s=float(track.get("crossfade_s", 3.0)),
    )
    stats.update({"id": tid, "status": "ok", "notes": notes})
    print(
        f"[{tid}] DONE: {stats['duration_s']:.1f}s | {stats['size_kb']:.0f} KB | "
        f"RMS {stats['rms_db']:.1f} dBFS | seam {stats['seam_delta']:.4f}"
        + (f" | {notes}" if notes else ""),
        flush=True,
    )
    return stats


def main() -> int:
    parser = argparse.ArgumentParser(description="Generate seamless looping island music via Lyria 3.5")
    parser.add_argument("--model", default="lyria-3.5", help="Lyria model ID (default: lyria-3.5)")
    parser.add_argument("--only", default="", help="Comma-separated track IDs to process")
    parser.add_argument("--reprocess-only", action="store_true", help="Re-run loop DSP on existing raw MP3s")
    parser.add_argument("--force", action="store_true", help="Regenerate even if output .ogg already exists")
    parser.add_argument("--workers", type=int, default=3, help="Parallel generation workers (default: 3)")
    parser.add_argument("--env-index", type=int, default=0, help="Index into discovered API key sources (default: 0)")
    args = parser.parse_args()

    tracks: list[dict] = json.loads(CATALOG_PATH.read_text(encoding="utf-8"))
    if args.only:
        wanted = {s.strip() for s in args.only.split(",") if s.strip()}
        tracks = [t for t in tracks if t["id"] in wanted]
        if not tracks:
            print(f"No tracks matched --only={args.only}", file=sys.stderr)
            return 1
        # Explicit --only implies regenerating that track unless --reprocess-only.
        force = True
    else:
        force = args.force

    client: genai.Client | None = None
    if not args.reprocess_only:
        keys = discover_api_keys()
        if not keys:
            print("ERROR: No GEMINI_API_KEY found in environment or fallback .env files.", file=sys.stderr)
            return 2
        if args.env_index >= len(keys):
            print(f"ERROR: --env-index={args.env_index} out of range (found {len(keys)} key source(s)).", file=sys.stderr)
            return 2
        source_label, api_key = keys[args.env_index]
        print(f"Using GEMINI_API_KEY from {source_label} ({len(keys)} source(s) available).", flush=True)
        client = genai.Client(api_key=api_key, http_options={"api_version": "v1beta"})

    results: list[dict] = []
    errors: list[tuple[str, Exception]] = []

    max_workers = max(1, min(args.workers, len(tracks)))
    if max_workers == 1:
        for tr in tracks:
            try:
                results.append(process_one(tr, client, args.model, args.reprocess_only, force))
            except Exception as exc:
                errors.append((tr["id"], exc))
                print(f"[{tr['id']}] ERROR: {exc}", file=sys.stderr, flush=True)
    else:
        with ThreadPoolExecutor(max_workers=max_workers) as pool:
            futs = {
                pool.submit(process_one, tr, client, args.model, args.reprocess_only, force): tr["id"]
                for tr in tracks
            }
            for fut in as_completed(futs):
                tid = futs[fut]
                try:
                    results.append(fut.result())
                except Exception as exc:
                    errors.append((tid, exc))
                    print(f"[{tid}] ERROR: {exc}", file=sys.stderr, flush=True)

    print("\nSummary:")
    for r in sorted(results, key=lambda x: x["id"]):
        rms_str = f"{r['rms_db']:.1f} dBFS" if not np.isnan(r["rms_db"]) else "-"
        seam_str = f"{r['seam_delta']:.4f}" if not np.isnan(r["seam_delta"]) else "-"
        print(
            f"  {r['id']:<18} {r['status']:<8} {r['duration_s']:5.1f}s  "
            f"{r['size_kb']:6.0f} KB  RMS {rms_str:<11} seam {seam_str}"
        )

    if errors:
        print(f"\nFailed ({len(errors)}):", file=sys.stderr)
        for tid, exc in errors:
            print(f"  {tid}: {exc}", file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
