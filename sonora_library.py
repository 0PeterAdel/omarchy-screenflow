#!/usr/bin/python3
"""ScreenFlow adapter for the documented Sonora CLI, no direct account access."""
import json
import re
import subprocess
import sys
from pathlib import Path

ENGINE = str(Path(__file__).resolve().with_name("sonora-engine"))


def call(*args):
    result = subprocess.run([ENGINE, "--json", *args], capture_output=True,
                            text=True, timeout=20, check=False)
    if result.returncode:
        raise RuntimeError(result.stderr.strip() or "Sonora command failed")
    return json.loads(result.stdout) if result.stdout.strip() else None


def link(provider, kind, identifier):
    identifier = str(identifier or "")
    if provider == "youtube":
        if kind == "track" and re.fullmatch(r"[A-Za-z0-9_-]{11}", identifier):
            return "https://music.youtube.com/watch?v=" + identifier
        if kind == "playlist":
            identifier = identifier.removeprefix("VL")
            if re.fullmatch(r"(?:PL|RD|UU|OLAK5uy_)[A-Za-z0-9_-]{2,}|LM|LL", identifier):
                return "https://music.youtube.com/playlist?list=" + identifier
    if provider == "spotify" and re.fullmatch(r"[A-Za-z0-9]{22}", identifier):
        return "https://open.spotify.com/" + kind + "/" + identifier
    return ""


def build_home(provider, current, queue, playlists):
    current = current or {}
    queue = queue or {}
    origin = current.get("origin") or {}
    recent_id = origin.get("id") if origin.get("kind") == "playlist" else None
    groups = {"suggested": [], "recent": [], "playlists": []}
    for group, entries in (("suggested", [e for e in queue.get("upcoming", []) if e.get("kind") == "suggested"]),
                           ("recent", queue.get("previous", []))):
        seen = set()
        for entry in entries:
            track = entry.get("track") or {}
            identifier = track.get("id")
            url = link(provider, "track", identifier)
            if not url or identifier in seen:
                continue
            seen.add(identifier)
            groups[group].append({**track, "link": url, "kind": "song", "provider": provider})
            if len(groups[group]) == 30:
                break
    for playlist in playlists or []:
        identifier = playlist.get("id")
        url = link(provider, "playlist", identifier)
        if not url:
            continue
        last = bool(recent_id and identifier == recent_id)
        groups["playlists"].append({"id": identifier, "title": playlist.get("name") or "Playlist",
            "by": "Last played playlist" if last else "Saved playlist",
            "kind": "playlist", "provider": provider, "link": url, "lastPlayed": last})
    groups["playlists"].sort(key=lambda item: not item["lastPlayed"])
    groups["playlists"] = groups["playlists"][:50]
    return {"provider": provider, **groups}


def home(provider):
    if call("provider") != provider:
        raise RuntimeError("Music source changed; refresh")
    current = call("current")
    queue = call("queue")
    playlists = call("playlist", "list")
    if call("provider") != provider:
        raise RuntimeError("Music source changed; refresh")
    return build_home(provider, current, queue, playlists)


def favorite(identifier, provider, wanted):
    # The public CLI addresses the currently playing track, not an arbitrary ID.
    # Check identity immediately before mutating; verify the observed state afterwards.
    now = call("current") or {}
    if ((now.get("track") or {}).get("id") != identifier
            or now.get("provider") != provider):
        raise RuntimeError("Track changed; try again")
    call("like", "on" if wanted == "on" else "off")
    after = call("current") or {}
    if ((after.get("track") or {}).get("id") != identifier
            or after.get("provider") != provider
            or after.get("liked") != (wanted == "on")):
        raise RuntimeError("Favorite could not be confirmed for the displayed track")
    return after


def self_test():
    assert link("youtube", "track", "RSE81Kc3zG4").endswith("RSE81Kc3zG4")
    assert link("youtube", "playlist", "VLPL12345").endswith("PL12345")
    assert not link("youtube", "playlist", "local:bad")
    assert not link("spotify", "track", "RSE81Kc3zG4")
    data = build_home("youtube", {"origin":{"kind":"playlist","id":"PL222"}},
        {"upcoming":[{"kind":"suggested","track":{"id":"RSE81Kc3zG4","title":"Track"}},
                     {"kind":"queued","track":{"id":"abcdefghijk","title":"Manual"}}]},
        [{"id":"PL111","name":"One"},{"id":"PL222","name":"Two"},{"id":"local:1","name":"Local"}])
    assert len(data["suggested"]) == 1
    assert data["playlists"][0]["id"] == "PL222" and len(data["playlists"]) == 2
    global call
    original = call
    calls = []
    state = {"track":{"id":"RSE81Kc3zG4"},"provider":"youtube","liked":False}
    def fake(*args):
        calls.append(args)
        if args[0] == "like":
            state["liked"] = args[1] == "on"
            return None
        return dict(state)
    try:
        call = fake
        try:
            favorite("wrong","youtube","on")
            raise AssertionError("wrong track accepted")
        except RuntimeError:
            assert not any(x[0]=="like" for x in calls)
        assert favorite("RSE81Kc3zG4","youtube","on")["liked"]
        assert not favorite("RSE81Kc3zG4","youtube","off")["liked"]
    finally:
        call = original
    print("PASS: exact playlist links, queue filtering, recent playlist, favorite identity guard")


if __name__ == "__main__":
    try:
        if sys.argv[1:] == ["--self-test"]:
            self_test()
        elif len(sys.argv) == 3 and sys.argv[1] == "home":
            print(json.dumps(home(sys.argv[2])))
        elif len(sys.argv) == 5 and sys.argv[1] == "favorite" and sys.argv[4] in ("on","off"):
            print(json.dumps(favorite(*sys.argv[2:])))
        else:
            raise RuntimeError("Invalid adapter command")
    except (RuntimeError, ValueError, OSError, subprocess.TimeoutExpired) as exc:
        print(str(exc), file=sys.stderr)
        sys.exit(1)
