import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import { test } from "node:test";
import { Game, cells } from "../public/game.js";

const levels = JSON.parse(readFileSync(new URL("../public/levels.json", import.meta.url)));

function memory() {
  const items = new Map();
  return { getItem: (key) => items.get(key) ?? null, setItem: (key, value) => items.set(key, value) };
}

function spell(game, word) {
  for (const letter of word) {
    game.touch(game.tiles.find((tile) => tile.letter === letter && !game.selection.includes(tile)));
  }
  game.submit();
}

test("finding every word completes the level", () => {
  const game = new Game(levels, memory());
  for (const { text } of game.level.words) {
    assert(!game.isComplete);
    spell(game, text);
    assert.equal(game.attempt.outcome, "found");
  }
  assert(game.isComplete);
  game.advance();
  assert.equal(game.number, 1);
  assert.equal(game.revealed.size, 0);
});

test("repeated, bonus and wrong words reveal nothing new", () => {
  const storage = memory();
  storage.setItem("progress", JSON.stringify({ number: 13, revealed: [] }));
  const game = new Game(levels, storage);
  const [{ text }] = game.level.words;
  spell(game, text);
  const { size } = game.revealed;
  for (const [word, outcome] of [
    [text, "repeated"],
    [game.level.bonus[0], "bonus"],
    [game.level.bonus[0], "repeated"],
    [text.slice(0, 2), "wrong"],
  ]) {
    spell(game, word);
    assert.equal(game.attempt.outcome, outcome);
  }
  assert.equal(game.revealed.size, size);
});

test("sliding back removes the last letter", () => {
  const game = new Game(levels, memory());
  const [first, second] = game.tiles;
  for (const tile of [first, second, first]) game.touch(tile);
  assert.deepEqual(game.selection, [first]);
  game.submit();
  assert.equal(game.attempt, null);
});

test("hints alone can finish a level", () => {
  const game = new Game(levels, memory());
  for (const _ of game.grid) game.hint();
  assert(game.isComplete);
});

test("progress survives a reload", () => {
  const storage = memory();
  const game = new Game(levels, storage);
  game.advance();
  game.hint();
  const reloaded = new Game(levels, storage);
  assert.equal(reloaded.number, 1);
  assert.deepEqual(reloaded.revealed, game.revealed);
});

test("every level is a valid crossword", () => {
  assert.equal(levels.length, 1000);
  for (const { letters, words, bonus } of levels) {
    const grid = new Map();
    for (const word of words) {
      cells(word).forEach((cell, i) => {
        assert.equal(grid.get(cell) ?? word.text[i], word.text[i], `${word.text} clashes in ${letters}`);
        grid.set(cell, word.text[i]);
      });
    }
    for (const word of [...words.map((word) => word.text), ...bonus]) {
      const left = [...letters];
      for (const letter of word) assert(left.includes(letter) && left.splice(left.indexOf(letter), 1), `${word} from ${letters}`);
    }
    // Every run of letters on the board is an intended word.
    assert.deepEqual(runs(grid), words.map((word) => word.text).sort(), `stray letters in ${letters}`);
  }
});

function runs(grid) {
  const words = [];
  for (const [dx, dy] of [[1, 0], [0, 1]]) {
    for (const start of grid.keys()) {
      let [x, y] = start.split(",").map(Number);
      if (grid.has(`${x - dx},${y - dy}`)) continue;
      let word = "";
      for (; grid.has(`${x},${y}`); x += dx, y += dy) word += grid.get(`${x},${y}`);
      if (word.length > 1) words.push(word);
    }
  }
  return words.sort();
}
