#!/usr/bin/python3
import json
import os
import re
import struct
import sys
import tempfile
import time
from pathlib import Path

ROOT = Path("/run/user") / str(os.getuid()) / "screenflow-web"
ROOT.mkdir(mode=0o700, parents=True, exist_ok=True)
os.chmod(ROOT, 0o700)


def atomic(path, obj):
    fd, tmp = tempfile.mkstemp(dir=ROOT)
    try:
        with os.fdopen(fd, "w") as stream:
            json.dump(obj, stream)
        os.replace(tmp, path)
    finally:
        try:
            os.unlink(tmp)
        except FileNotFoundError:
            pass


def load(path):
    try:
        return json.loads(path.read_text())
    except (OSError, ValueError):
        return {}


def norm(value):
    return " ".join(str(value).casefold().split())


def valid(token):
    return isinstance(token, str) and re.fullmatch(r"[a-f0-9]{32}", token)


def clean(value, limit):
    return str(value or "").replace("\x00", "")[:limit]


def cover(value):
    value = clean(value, 2048)
    return value if re.match(
        r"^https://(?:[a-z0-9-]+\.)*(?:googleusercontent\.com|ytimg\.com|ggpht\.com)/",
        value,
        re.I,
    ) else ""


def safe_count(value):
    return value if isinstance(value, int) and 0 <= value <= 100000 else None


def playlist_data(value):
    if not isinstance(value, dict):
        return None
    identifier = clean(value.get("id"), 128)
    if identifier.startswith("VL"):
        identifier = identifier[2:]
    if not re.fullmatch(r"[A-Za-z0-9_-]{2,128}", identifier):
        return None

    kind = clean(value.get("kind"), 16)
    if identifier.startswith(("OLAK5uy_", "MPREb_")):
        kind = "album"
    elif identifier.startswith("RD") or identifier in ("LM", "LL"):
        kind = "mix"
    elif kind not in ("playlist", "album", "mix"):
        kind = "playlist"

    return {
        "id": identifier,
        "kind": kind,
        "title": clean(value.get("title"), 300),
        "owner": clean(value.get("owner"), 200),
        "cover": cover(value.get("cover")),
        "url": "https://music.youtube.com/playlist?list=" + identifier,
        "trackCount": safe_count(value.get("trackCount")),
        "page": clean(value.get("page"), 128),
    }


def track_data(value, token):
    if not isinstance(value, dict):
        return None
    index = value.get("index")
    if not isinstance(index, int) or not 0 <= index < 100:
        return None
    title = clean(value.get("title"), 300)
    if not title:
        return None
    video_id = clean(value.get("videoId"), 11)
    if not re.fullmatch(r"[A-Za-z0-9_-]{11}", video_id):
        video_id = ""
    return {
        "index": index,
        "id": token + "-" + str(index),
        "videoId": video_id,
        "url": "https://music.youtube.com/watch?v=" + video_id if video_id else "",
        "title": title,
        "by": clean(value.get("by"), 300),
        "album": clean(value.get("album"), 300),
        "duration": clean(value.get("duration"), 32),
        "cover": cover(value.get("cover")),
        "current": bool(value.get("current")),
    }


def normalise(message, timestamp=None):
    token = message.get("token")
    if message.get("type") != "queue" or not valid(token):
        return None

    tracks = []
    raw_tracks = message.get("tracks", [])
    if isinstance(raw_tracks, list):
        for item in raw_tracks[:100]:
            track = track_data(item, token)
            if track:
                tracks.append(track)

    now = message.get("nowPlaying")
    if not isinstance(now, dict):
        now = {}
    now_playing = {
        "title": clean(now.get("title"), 300),
        "artist": clean(now.get("artist"), 300),
        "album": clean(now.get("album"), 300),
        "cover": cover(now.get("cover")),
    }
    return {
        "token": token,
        "current": clean(message.get("current"), 300),
        "tracks": tracks,
        "playlist": playlist_data(message.get("playlist")),
        "nowPlaying": now_playing,
        "pageTitle": clean(message.get("pageTitle"), 300),
        "time": time.time() if timestamp is None else timestamp,
    }


def snapshots(title):
    for path in ROOT.glob("queue-*.json"):
        queue = load(path)
        if time.time() - queue.get("time", 0) < 8 and norm(queue.get("current", "")) == norm(title):
            yield queue


def read_queue(title):
    return max(snapshots(title), key=lambda queue: queue["time"], default={})


def handle(message):
    queue = normalise(message)
    if not queue:
        return {}
    token = queue["token"]
    atomic(ROOT / ("queue-" + token + ".json"), queue)

    command_path = ROOT / ("select-" + token + ".json")
    command = load(command_path)
    if command:
        command_path.unlink(missing_ok=True)
        valid_track = any(
            track["index"] == command.get("index")
            and track["title"] == command.get("title")
            for track in queue["tracks"]
        )
        if (
            time.time() - command.get("time", 0) < 5
            and command.get("current") == queue["current"]
            and valid_track
        ):
            return {"select": command}
    return {}


def self_test():
    token = "a" * 32
    message = {
        "type": "queue",
        "token": token,
        "current": "Current song",
        "tracks": [{
            "index": 0,
            "videoId": "RSE81Kc3zG4",
            "title": "Current song",
            "by": "Artist",
            "album": "Album",
            "duration": "3:42",
            "cover": "https://lh3.googleusercontent.com/artwork",
            "current": True,
        }],
        "playlist": {
            "id": "VLPL12345",
            "kind": "playlist",
            "title": "Road Trip",
            "owner": "Peter",
            "trackCount": 18,
            "cover": "https://lh3.googleusercontent.com/playlist",
        },
        "nowPlaying": {"title": "Current song", "artist": "Artist", "album": "Album"},
    }
    result = normalise(message, timestamp=123)
    assert result["playlist"]["id"] == "PL12345"
    assert result["playlist"]["url"].endswith("list=PL12345")
    assert result["playlist"]["trackCount"] == 18
    assert result["tracks"][0]["url"].endswith("v=RSE81Kc3zG4")
    assert result["tracks"][0]["duration"] == "3:42"
    assert result["tracks"][0]["cover"].startswith("https://")
    invalid = normalise({**message, "playlist": {"id": "local:bad"}})
    assert invalid["playlist"] is None
    assert normalise({**message, "token": "bad"}) is None
    print("PASS: YouTube Music playlist metadata and queue sanitisation")


if __name__ == "__main__":
    if sys.argv[1:] == ["--self-test"]:
        self_test()
    elif len(sys.argv) > 1 and sys.argv[1] == "read" and len(sys.argv) == 3:
        print(json.dumps(read_queue(sys.argv[2])))
    elif len(sys.argv) > 1 and sys.argv[1] == "select" and len(sys.argv) == 6:
        token, index, title, current = sys.argv[2:6]
        queue = load(ROOT / ("queue-" + token + ".json")) if valid(token) else {}
        valid_track = any(
            track.get("index") == int(index) and track.get("title") == title
            for track in queue.get("tracks", [])
        )
        if (
            queue
            and time.time() - queue.get("time", 0) < 8
            and queue.get("current") == current
            and valid_track
        ):
            atomic(ROOT / ("select-" + token + ".json"), {
                "token": token, "index": int(index), "title": title,
                "current": current, "time": time.time(),
            })
            print("queued")
        else:
            sys.exit(2)
    else:
        header = sys.stdin.buffer.read(4)
        if len(header) == 4:
            size = struct.unpack("=I", header)[0]
            if 0 < size <= 262144:
                try:
                    reply = handle(json.loads(sys.stdin.buffer.read(size)))
                except (ValueError, TypeError, OSError):
                    reply = {}
                data = json.dumps(reply).encode()
                sys.stdout.buffer.write(struct.pack("=I", len(data)) + data)
                sys.stdout.buffer.flush()
