const { test } = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const vm = require('node:vm');
const path = require('node:path');

const source = fs.readFileSync(path.join(__dirname, '..', 'ScreenFlow.qml'), 'utf8');
const names = ['artist', 'trackKey', 'isCurrent', 'requestPlaybackFocus', 'syncPlaybackFocus', 'updateQueue', 'showSonoraQueue', 'focusOnOpen'];
// Execute the actual QML JavaScript helpers, not a duplicate implementation.
// QML bindings/signals and rendering still require the desktop smoke test.
function extract(name) {
  const start = source.indexOf('function ' + name + '(');
  assert.notEqual(start, -1, 'Missing QML helper: ' + name);
  const lineEnd = source.indexOf('\n', start);
  const line = source.slice(start, lineEnd);
  if (line.trimEnd().endsWith('}')) return line;
  const tail = source.slice(start);
  const end = tail.search(/\n {1,2}\}/);
  assert.notEqual(end, -1, 'Missing helper terminator: ' + name);
  return tail.slice(0, end + tail.slice(end).indexOf('}') + 1);
}
const A = { id: 'a', title: 'Track A', by: 'Artist' };
const B = { id: 'b', title: 'Track B', by: 'Artist' };
const C = { id: 'c', title: 'Track C', by: 'Artist' };
const D = { id: 'd', title: 'Track D', by: 'Artist' };
function fixture() {
  const jobs = [];
  const state = {
    followQueue: true, nativeTrackActive: true, homeMode: false, searchMode: false,
    playbackFocusPending: false, playbackFocusKey: 'a',
    selected: 0, player: { trackTitle: A.title, trackArtist: A.by },
    homeTracks: [{id:'playlist', title:'Saved playlist', kind:'playlist'}], hits: [D],
    queueSnapshot: '', queueData: { current: null, upcoming: [] },
    Qt: { callLater: fn => jobs.push(fn) },
    get tracks() {
      if (this.homeMode) return this.homeTracks;
      if (this.searchMode && this.hits.length) return this.hits;
      return (this.queueData.current ? [this.queueData.current.track] : [])
        .concat(this.queueData.upcoming.map(row => row.track));
    }
  };
  state.root = state;
  vm.createContext(state);
  vm.runInContext(names.map(extract).join('\n'), state);
  const flush = () => { while (jobs.length) jobs.shift()(); };
  const queue = (current, upcoming) => {
    state.updateQueue(JSON.stringify({ current: { track: current }, upcoming: upcoming.map(track => ({ track })) }));
    flush();
    state.syncPlaybackFocus(); // model QML onTracksChanged
  };
  const playing = track => {
    state.player.trackTitle = track.title;
    state.playbackFocusKey = track.id;
    state.requestPlaybackFocus(); // model onPlaybackFocusKeyChanged
    flush();
  };
  queue(A, [B, C]);
  state.requestPlaybackFocus();
  flush();
  return { state, queue, playing, flush };
}
test('opening focuses the current track', () => {
  const { state } = fixture();
  assert.equal(state.selected, 0);
  assert.equal(state.playbackFocusPending, false);
});
test('manual card navigation survives repeated sync calls', () => {
  const { state } = fixture();
  state.selected = 2;
  state.syncPlaybackFocus();
  assert.equal(state.selected, 2);
});
test('manual selection survives a queue reorder by track identity', () => {
  const { state, queue } = fixture();
  state.selected = 2;
  queue(A, [C, B]);
  assert.equal(state.tracks[state.selected].id, C.id);
});
test('actual playback transition overrides the old browsing cursor', () => {
  const { state, playing } = fixture();
  state.selected = 2;
  playing(B);
  assert.equal(state.tracks[state.selected].id, B.id);
});
test('late queue data keeps the focus request pending until the track exists', () => {
  const { state, queue, playing } = fixture();
  playing(D);
  assert.equal(state.playbackFocusPending, true);
  queue(D, [C, A]);
  assert.equal(state.tracks[state.selected].id, D.id);
  assert.equal(state.playbackFocusPending, false);
});
test('search or library browsing does not get interrupted', () => {
  const { state, playing } = fixture();
  state.followQueue = false;
  state.selected = 2;
  playing(B);
  assert.equal(state.selected, 2);
  assert.equal(state.playbackFocusPending, true);
});
test('returning to playback restores current focus', () => {
  const { state, playing, flush } = fixture();
  state.followQueue = false;
  playing(B);
  state.followQueue = true;
  state.requestPlaybackFocus();
  flush();
  assert.equal(state.tracks[state.selected].id, B.id);
});
test('reopening restores current focus after deliberate browsing', () => {
  const { state, flush } = fixture();
  state.selected = 2;
  state.requestPlaybackFocus();
  flush();
  assert.equal(state.selected, 0);
});

test('opening during native Sonora playback leaves the saved-playlist view', () => {
  const { state, flush } = fixture();
  state.homeMode = true;
  state.followQueue = false;
  assert.equal(state.tracks[state.selected].kind, 'playlist');
  state.focusOnOpen();
  assert.equal(state.homeMode, false);
  assert.equal(state.searchMode, false);
  state.followQueue = true; // model the QML binding update
  flush();
  assert.equal(state.tracks[state.selected].id, A.id);
  assert.equal(state.playbackFocusPending, false);
});
test('opening during native Sonora playback leaves stale search results', () => {
  const { state, flush } = fixture();
  state.searchMode = true;
  state.selected = 0;
  assert.equal(state.tracks[state.selected].id, D.id);
  state.focusOnOpen();
  flush();
  assert.equal(state.searchMode, false);
  assert.equal(state.selected, 0);
});
test('new native playback while visible leaves the library', () => {
  const { state, flush } = fixture();
  state.homeMode = true;
  state.selected = 2;
  state.showSonoraQueue();
  flush();
  assert.equal(state.homeMode, false);
  assert.equal(state.selected, 0);
});
test('opening without a native current track preserves the library', () => {
  const { state, flush } = fixture();
  state.nativeTrackActive = false;
  state.homeMode = true;
  state.followQueue = false;
  state.focusOnOpen();
  state.showSonoraQueue();
  flush();
  assert.equal(state.homeMode, true);
});
test('native playback detection and reopening are wired to the QML signals', () => {
  assert.match(source, /nativeTrackActive:!!sonoraPlayer&&player===sonoraPlayer&&!!player\.trackTitle/);
  assert.match(source, /onNativeTrackActiveChanged:if\(nativeTrackActive&&shown\)showSonoraQueue\(\)/);
  assert.match(source, /onShownChanged:if\(shown\)focusOnOpen\(\)/);
});
