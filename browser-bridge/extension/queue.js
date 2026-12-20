(() => {
  const token = crypto.randomUUID().replaceAll("-", "");
  const clean = (value, limit = 300) => String(value || "").replace(/\s+/g, " ").trim().slice(0, limit);
  const text = (element, selector) => {
    if (!element) return "";
    const node = element.querySelector(selector);
    return clean(node?.textContent || node?.getAttribute?.("title") || "");
  };
  const firstText = (element, selectors) => {
    for (const selector of selectors) {
      const value = text(element, selector);
      if (value) return value;
    }
    return "";
  };
  const firstElement = (element, selectors) => {
    for (const selector of selectors) {
      const value = element?.querySelector(selector);
      if (value) return value;
    }
    return null;
  };
  const imageUrl = (element, selectors) => {
    const image = firstElement(element, selectors);
    return image?.currentSrc || image?.src || "";
  };
  const videoIdFrom = (element) => {
    const link = element?.querySelector('a[href*="watch?v="]');
    const href = link?.href || link?.getAttribute?.("href") || "";
    try {
      const id = new URL(href, location.href).searchParams.get("v") || "";
      return /^[A-Za-z0-9_-]{11}$/.test(id) ? id : "";
    } catch (_) {
      return "";
    }
  };
  const collectionKind = (id) => {
    if (/^(?:OLAK5uy_|MPREb_)/.test(id)) return "album";
    if (/^RD/.test(id) || id === "LM" || id === "LL") return "mix";
    return "playlist";
  };

  function collectPlaylist() {
    let id = "";
    try {
      id = new URL(location.href).searchParams.get("list") || "";
    } catch (_) {}
    if (!/^[A-Za-z0-9_-]{2,128}$/.test(id)) return null;

    const title = firstText(document, [
      "ytmusic-detail-header-renderer h1",
      "ytmusic-responsive-header-renderer h1",
      "ytmusic-playlist-header-renderer h1",
      "ytmusic-header-renderer #title"
    ]);
    const subtitle = firstText(document, [
      "ytmusic-detail-header-renderer #subtitle",
      "ytmusic-responsive-header-renderer #subtitle",
      "ytmusic-playlist-header-renderer #subtitle"
    ]);
    const countMatch = subtitle.match(/([\d,]+)\s+(?:songs?|tracks?|videos?)/i);
    const owner = firstText(document, [
      "ytmusic-detail-header-renderer #subtitle a",
      "ytmusic-responsive-header-renderer #subtitle a",
      "ytmusic-playlist-header-renderer #subtitle a"
    ]);
    const cover = imageUrl(document, [
      "ytmusic-detail-header-renderer img",
      "ytmusic-responsive-header-renderer img",
      "ytmusic-playlist-header-renderer img"
    ]);
    return {
      id,
      kind: collectionKind(id),
      title,
      owner,
      cover,
      url: "https://music.youtube.com/playlist?list=" + encodeURIComponent(id),
      trackCount: countMatch ? Number(countMatch[1].replace(/,/g, "")) : null,
      page: location.pathname || ""
    };
  }

  function collect() {
    const rows = [...document.querySelectorAll("ytmusic-player-queue-item")].slice(0, 100);
    const tracks = rows.map((element, index) => {
      const title = firstText(element, [
        ".song-title, #song-title, yt-formatted-string.song-title",
        "yt-formatted-string.title",
        "#title"
      ]);
      const by = firstText(element, [".byline, #byline, .subtitle"]);
      const album = firstText(element, [".album, #album"]);
      const duration = firstText(element, [".duration, #duration"]);
      const image = element.querySelector("img");
      return {
        index,
        videoId: videoIdFrom(element),
        title,
        by,
        album,
        duration,
        cover: image?.currentSrc || image?.src || "",
        current: element.hasAttribute("selected")
          || element.getAttribute("aria-selected") === "true"
          || element.getAttribute("play-button-state") === "playing"
      };
    }).filter(track => track.title);

    const bar = document.querySelector("ytmusic-player-bar");
    const metadata = navigator.mediaSession?.metadata;
    const current = clean(metadata?.title)
      || text(bar, ".title, .title.ytmusic-player-bar")
      || tracks.find(track => track.current)?.title
      || "";
    const nowPlaying = {
      title: clean(metadata?.title) || current,
      artist: clean(metadata?.artist) || text(bar, ".byline, .subtitle"),
      album: clean(metadata?.album),
      cover: metadata?.artwork?.[0]?.src || imageUrl(bar, ["img"])
    };
    return {
      rows,
      tracks,
      current,
      nowPlaying,
      playlist: collectPlaylist(),
      pageTitle: clean(document.title)
    };
  }

  let busy = false;
  async function sync() {
    if (busy) return;
    busy = true;
    try {
      const snapshot = collect();
      if (!snapshot.current) return;
      const reply = await browser.runtime.sendMessage({
        type: "queue",
        token,
        current: snapshot.current,
        tracks: snapshot.tracks,
        nowPlaying: snapshot.nowPlaying,
        playlist: snapshot.playlist,
        pageTitle: snapshot.pageTitle
      });
      if (reply?.select && reply.select.token === token) {
        const fresh = collect();
        const selected = fresh.tracks.find(track =>
          track.index === reply.select.index && track.title === reply.select.title
        );
        if (selected && fresh.current === reply.select.current) {
          const element = fresh.rows[selected.index];
          const button = element?.querySelector(
            "ytmusic-play-button-renderer, #play-button, .play-button"
          );
          (button || element)?.click();
        }
      }
    } catch (_) {
      // The bridge is optional; MPRIS playback remains unaffected if it is unavailable.
    } finally {
      busy = false;
    }
  }

  setInterval(sync, 2000);
  sync();
})();
