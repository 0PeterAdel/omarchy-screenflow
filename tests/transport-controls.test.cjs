const { test } = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const vm = require('node:vm');
const path = require('node:path');
const source = fs.readFileSync(path.join(__dirname, '..', 'ScreenFlow.qml'), 'utf8');
const names = ['isNativeTransport','canShuffle','canRepeat','repeatMode','shuffleMode','toggleShuffle','cycleRepeat','playPause','nextTrack','previousTrack'];
function fixture(player) {
  const state = { player, sonoraPlayer:null, engineReady:false, currentState:{}, nativeTransportBusy:false, nativeWrites:[], writeNativeTransport(action,value){state.nativeWrites.push([action,value]);}, tracks: [], MprisLoopState: { None: 0, Track: 1, Playlist: 2 } };
  vm.createContext(state);
  const functions = names.map(name => {
    const line = source.split('\n').find(line => line.trimStart().startsWith('function '+name+'(') && !line.includes('):void'));
    assert.ok(line, 'Missing helper: '+name);
    return line;
  });
  vm.runInContext(functions.join('\n'), state);
  return state;
}
function player(overrides={}) {
  return {canControl:true, shuffleSupported:true, loopSupported:true, shuffle:false, loopState:0, ...overrides};
}
test('repeat cycles off, all, one, off on the active session', () => {
  const p=player(), s=fixture(p);
  for (const [before, after, value] of [['off','all',2],['all','one',1],['one','off',0]]) {
    assert.equal(s.repeatMode(p),before);
    s.cycleRepeat();
    assert.equal(p.loopState,value);
    assert.equal(s.repeatMode(p),after);
  }
});
test('shuffle toggles and reads current player state', () => {
  const p=player(), s=fixture(p);
  s.toggleShuffle(); assert.equal(p.shuffle,true);
  s.toggleShuffle(); assert.equal(p.shuffle,false);
});
test('unsupported, uncontrollable and missing players are not written', () => {
  for (const p of [null,player({canControl:false}),player({loopSupported:false,shuffleSupported:false})]) {
    const s=fixture(p);
    assert.equal(s.canShuffle(p),false);
    assert.equal(s.repeatMode(p),'unavailable');
    s.toggleShuffle(); s.cycleRepeat();
    if(p){assert.equal(p.shuffle,false); assert.equal(p.loopState,0);}
  }
});
test('switching sessions never changes the old player', () => {
  const a=player(), b=player({loopState:2}), s=fixture(a);
  s.player=b;
  s.toggleShuffle(); s.cycleRepeat();
  assert.equal(a.shuffle,false); assert.equal(a.loopState,0);
  assert.equal(b.shuffle,true); assert.equal(b.loopState,1);
});
test('unknown loop state is not overwritten', () => {
  const p=player({loopState:99}), s=fixture(p);
  assert.equal(s.repeatMode(p),'unavailable'); s.cycleRepeat(); assert.equal(p.loopState,99);
});
test('play pause, next and previous honor capability guards', () => {
  const calls=[], p=player({canTogglePlaying:true,canGoNext:true,canGoPrevious:true,
    togglePlaying:()=>calls.push('playPause'),next:()=>calls.push('next'),previous:()=>calls.push('previous')});
  const s=fixture(p);
  s.playPause(); s.nextTrack(); s.previousTrack();
  assert.deepEqual(calls,['playPause','next','previous']);
  p.canTogglePlaying=p.canGoNext=p.canGoPrevious=false;
  s.playPause(); s.nextTrack(); s.previousTrack();
  assert.equal(calls.length,3);
});

test('native Sonora ignores stale MPRIS state and writes explicit CLI values', () => {
  const p=player({shuffle:false,loopState:2}), s=fixture(p);
  s.sonoraPlayer=p; s.engineReady=true; s.currentState={shuffle:true,repeat:'one'};
  assert.equal(s.shuffleMode(p),true); assert.equal(s.repeatMode(p),'one');
  s.toggleShuffle(); s.cycleRepeat();
  assert.deepEqual(s.nativeWrites,[['shuffle','off'],['repeat','off']]);
  assert.equal(p.shuffle,false); assert.equal(p.loopState,2);
});
test('native controls wait for authoritative state and pending writes', () => {
  const p=player(), s=fixture(p);
  s.sonoraPlayer=p; s.engineReady=true;
  assert.equal(s.canShuffle(p),false); assert.equal(s.repeatMode(p),'unavailable');
  s.toggleShuffle(); s.cycleRepeat();
  s.currentState={shuffle:false,repeat:'all'}; s.nativeTransportBusy=true;
  s.toggleShuffle(); s.cycleRepeat();
  assert.equal(s.nativeWrites.length,0);
});
test('external player keeps using MPRIS while native CLI state is present', () => {
  const p=player(), other=player({loopState:2}), s=fixture(p);
  s.sonoraPlayer=p; s.engineReady=true; s.currentState={shuffle:true,repeat:'one'};
  s.player=other;
  s.toggleShuffle(); s.cycleRepeat();
  assert.equal(other.shuffle,true); assert.equal(other.loopState,1);
  assert.equal(s.nativeWrites.length,0);
});
