const { test } = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const vm = require('node:vm');
const path = require('node:path');
const { randomUUID } = require('node:crypto');

const source = fs.readFileSync(
  path.join(__dirname, '..', 'browser-bridge', 'extension', 'queue.js'),
  'utf8'
);

function node(value, attrs = {}) {
  return {
    textContent: value,
    currentSrc: attrs.src || '',
    src: attrs.src || '',
    href: attrs.href || '',
    querySelector(selector) { return attrs.children?.[selector] || null; },
    getAttribute(name) { return attrs[name] || ''; },
    hasAttribute(name) { return Boolean(attrs[name]); },
    click() {}
  };
}

async function runCollector({ href, list = true } = {}) {
  const row = node('', {
    selected: true,
    children: {
      '.song-title, #song-title, yt-formatted-string.song-title': node('Current song'),
      '.byline, #byline, .subtitle': node('Artist'),
      '.album, #album': node('Album'),
      '.duration, #duration': node('3:42'),
      'a[href*="watch?v="]': node('', { href: 'https://music.youtube.com/watch?v=RSE81Kc3zG4' }),
      'img': node('', { src: 'https://lh3.googleusercontent.com/track-art' })
    }
  });
  const bar = node('', {
    children: {
      '.title, .title.ytmusic-player-bar': node('Current song'),
      '.byline, .subtitle': node('Artist')
    }
  });
  const image = node('', { src: 'https://lh3.googleusercontent.com/playlist-art' });
  const document = {
    title: 'Current song - YouTube Music',
    querySelector(selector) {
      const map = {
        'ytmusic-player-bar': bar,
        'ytmusic-detail-header-renderer h1': list ? node('Road Trip') : null,
        'ytmusic-responsive-header-renderer h1': null,
        'ytmusic-playlist-header-renderer h1': null,
        'ytmusic-header-renderer #title': null,
        'ytmusic-detail-header-renderer #subtitle': list ? node('Peter · 18 songs') : null,
        'ytmusic-responsive-header-renderer #subtitle': null,
        'ytmusic-playlist-header-renderer #subtitle': null,
        'ytmusic-detail-header-renderer #subtitle a': list ? node('Peter') : null,
        'ytmusic-responsive-header-renderer #subtitle a': null,
        'ytmusic-playlist-header-renderer #subtitle a': null,
        'ytmusic-detail-header-renderer img': list ? image : null,
        'ytmusic-responsive-header-renderer img': null,
        'ytmusic-playlist-header-renderer img': null
      };
      return map[selector] || null;
    },
    querySelectorAll(selector) {
      return selector === 'ytmusic-player-queue-item' ? [row] : [];
    }
  };
  let sent;
  const context = {
    URL,
    location: {
      href: href || 'https://music.youtube.com/watch?v=RSE81Kc3zG4&list=PL12345',
      pathname: '/watch'
    },
    document,
    navigator: { mediaSession: { metadata: {
      title: 'Current song',
      artist: 'Artist',
      album: 'Album',
      artwork: [{ src: 'https://lh3.googleusercontent.com/media-art' }]
    } } },
    crypto: { randomUUID },
    browser: { runtime: { sendMessage: async message => { sent = message; return {}; } } },
    setInterval() {}
  };
  vm.runInNewContext(source, context);
  await new Promise(resolve => setImmediate(resolve));
  return sent;
}

test('captures playlist identity and richer track metadata', async () => {
  const message = await runCollector({});
  assert.equal(message.playlist.id, 'PL12345');
  assert.equal(message.playlist.kind, 'playlist');
  assert.equal(message.playlist.title, 'Road Trip');
  assert.equal(message.playlist.owner, 'Peter');
  assert.equal(message.playlist.trackCount, 18);
  assert.equal(message.playlist.url, 'https://music.youtube.com/playlist?list=PL12345');
  assert.equal(message.tracks[0].videoId, 'RSE81Kc3zG4');
  assert.equal(message.tracks[0].duration, '3:42');
  assert.equal(message.nowPlaying.album, 'Album');
});

test('keeps current-track capture working without playlist context', async () => {
  const message = await runCollector({
    href: 'https://music.youtube.com/watch?v=RSE81Kc3zG4',
    list: false
  });
  assert.equal(message.playlist, null);
  assert.equal(message.current, 'Current song');
  assert.equal(message.tracks.length, 1);
});
