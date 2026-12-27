/** The rules, with no knowledge of the page. */
export class Game {
  selection = [];
  /** The last word tried: { word, outcome: "found" | "bonus" | "repeated" | "wrong" } */
  attempt = null;

  constructor(levels, storage) {
    this.levels = levels;
    this.storage = storage;
    const saved = JSON.parse(storage.getItem("progress")) ?? { number: 0, revealed: [] };
    this.#load(saved.number, saved.revealed);
  }

  get word() { return this.selection.map((tile) => tile.letter).join(""); }
  get isComplete() { return this.revealed.size === this.grid.size; }

  /** Adds a letter, or takes the last one back when the finger returns to the letter before it. */
  touch(tile) {
    if (this.isComplete) return;
    if (this.selection.length > 1 && this.selection.at(-2) === tile) {
      this.selection.pop();
    } else if (!this.selection.includes(tile)) {
      this.attempt = null;
      this.selection.push(tile);
    }
  }

  submit() {
    const { word } = this;
    this.selection = [];
    if (word.length < 2) return;

    const match = this.level.words.find((candidate) => candidate.text === word);
    let outcome = "wrong";
    if (match) {
      outcome = this.isFound(match) ? "repeated" : "found";
      this.#reveal(cells(match));
    } else if (this.level.bonus.includes(word)) {
      outcome = this.foundBonus.has(word) ? "repeated" : "bonus";
      this.foundBonus.add(word);
    }
    this.attempt = { word, outcome };
  }

  shuffle() {
    const before = this.tiles;
    while (this.tiles.every((tile, i) => tile === before[i])) {
      this.tiles = before
        .map((tile) => ({ tile, order: Math.random() }))
        .sort((a, b) => a.order - b.order)
        .map(({ tile }) => tile);
    }
  }

  hint() {
    const cell = this.level.words.flatMap(cells).find((cell) => !this.revealed.has(cell));
    if (cell) this.#reveal([cell]);
  }

  advance() {
    this.#load(this.number + 1, []);
    this.#save();
  }

  isFound(word) { return cells(word).every((cell) => this.revealed.has(cell)); }

  /** `number` is zero-based and keeps counting when the levels wrap around. */
  #load(number, revealed) {
    this.number = number;
    this.level = this.levels[number % this.levels.length];
    this.grid = new Map(this.level.words.flatMap((word) => cells(word).map((cell, i) => [cell, word.text[i]])));
    this.revealed = new Set(revealed.filter((cell) => this.grid.has(cell)));
    this.tiles = [...this.level.letters].map((letter) => ({ letter }));
    this.selection = [];
    this.attempt = null;
    this.foundBonus = new Set();
  }

  #reveal(cells) {
    for (const cell of cells) this.revealed.add(cell);
    this.#save();
  }

  #save() {
    this.storage.setItem("progress", JSON.stringify({ number: this.number, revealed: [...this.revealed] }));
  }
}

/** The "x,y" of each letter in a word. */
export function cells({ text, x, y, down }) {
  return [...text].map((_, i) => (down ? `${x},${y + i}` : `${x + i},${y}`));
}
