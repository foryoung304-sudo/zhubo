import assert from 'node:assert/strict';
import fs from 'node:fs';
import { GameState } from './engine/gameState.mjs';
import { StageSettlement } from './engine/stageSettlement.mjs';
const read = name => JSON.parse(fs.readFileSync(new URL(`../data/${name}.json`, import.meta.url)));
const config = read('config_and_screens'), dict = read('state_dictionary'), endings = read('endings_and_talents');
const fresh = () => new GameState(config, dict, endings);
let total = 0;
for (const chapter of [1, 2, 6]) {
  for (const [key, value, delta, expected] of [
    ['stamina', 1, -1, 'D01'], ['wallet', 1, -1, 'D02'], ['rep', -19, -1, 'D03'], ['heat', 1, -1, 'D04'],
  ]) {
    const state = fresh(); state.currentChapter = chapter; state.fiveDim[key] = value;
    state.applyFiveDimDelta({ [key]: delta });
    assert.equal(state.triggeredEnding, expected); total++;
  }
}
for (const rep of [0, -1, -19]) {
  const state = fresh(); state.fiveDim.rep = rep; state.checkFiveDimDeath();
  assert.equal(state.isDead, false); total++;
}
for (const [haters, mind, ending] of [[99, 7, null], [100, 7, 'D05'], [100, 8, null]]) {
  const state = fresh(); state.haterPct = haters; state.attributes['心态'] = mind; state.checkFiveDimDeath();
  assert.equal(state.triggeredEnding, ending); total++;
}
const settlement = new StageSettlement(config);
for (const key of ['stamina', 'wallet']) {
  const state = fresh(); state.fiveDim[key] = 0;
  const before = structuredClone(state.fiveDim), result = settlement.settleChapter(state);
  assert.equal(state.triggeredEnding, key === 'stamina' ? 'D01' : 'D02');
  assert.deepEqual(state.fiveDim, before); assert.equal(result.netWalletGain, 0); total++;
}
{
  const state = fresh(); state.fiveDim.heat = 15;
  const result = settlement.settleChapter(state);
  assert.equal(state.triggeredEnding, 'D04'); assert.equal(result.netFansGain, 0); total++;
}
for (const id of ['D12', 'D13', 'H01']) {
  const state = fresh(); state.triggerEnding(id); state.fiveDim.wallet = 0;
  const before = structuredClone(state.fiveDim); settlement.settleChapter(state);
  assert.equal(state.triggeredEnding, id); assert.deepEqual(state.fiveDim, before); total++;
}
console.log(`Result: All ${total} audit death assertions PASSED`);
