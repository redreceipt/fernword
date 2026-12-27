import { Game, cells } from "./game.js";
import { drawScenery } from "./scenery.js";

const $ = (id) => document.getElementById(id);
const levels = await (await fetch("levels.json")).json();
const game = new Game(levels, localStorage);

let cellViews, tileViews, finger, clearing;

function showLevel() {
  $("title").textContent = `Level ${game.number + 1}`;
  drawScenery($("scenery"), game.number);

  const spots = [...game.grid.keys()].map((cell) => cell.split(",").map(Number));
  $("cells").style.setProperty("--columns", Math.max(...spots.map(([x]) => x)) + 1);
  $("cells").style.setProperty("--rows", Math.max(...spots.map(([, y]) => y)) + 1);
  cellViews = new Map([...game.grid.keys()].map((cell, i) => {
    const view = element("cell");
    view.style.gridArea = `${spots[i][1] + 1} / ${spots[i][0] + 1}`;
    return [cell, view];
  }));
  $("cells").replaceChildren(...cellViews.values());

  tileViews = new Map(game.tiles.map((tile) => [tile, element("tile", tile.letter)]));
  $("tiles").replaceChildren(...tileViews.values());
  update();
}

function update() {
  for (const [cell, view] of cellViews) {
    const revealed = game.revealed.has(cell);
    view.classList.toggle("revealed", revealed);
    view.textContent = revealed ? game.grid.get(cell) : "";
  }
  $("cells").ariaLabel = game.level.words.map((word) => {
    const letters = cells(word).map((cell, i) => (game.revealed.has(cell) ? word.text[i] : "blank"));
    return `${word.down ? "Down" : "Across"}: ${game.isFound(word) ? word.text : letters.join(" ")}`;
  }).join(". ");

  for (const [tile, view] of tileViews) {
    const [x, y] = center(tile);
    view.style.left = `${x}%`;
    view.style.top = `${y}%`;
    view.classList.toggle("selected", game.selection.includes(tile));
  }
  const points = game.selection.map(center);
  if (finger && points.length) points.push(finger);
  $("line").setAttribute("points", points.join(" "));

  const { attempt } = game;
  $("word").className = attempt?.outcome ?? "";
  $("word").textContent = attempt ? attempt.word + (attempt.outcome === "bonus" ? " +bonus" : "") : game.word;
  $("wheel").classList.toggle("complete", game.isComplete);
}

function submit() {
  // Already moving on; finishing twice would skip a level.
  if (game.isComplete) return;
  game.submit();
  update();
  clearTimeout(clearing);
  clearing = setTimeout(() => {
    game.attempt = null;
    update();
  }, 1000);
  finishIfComplete();
}

function finishIfComplete() {
  if (!game.isComplete) return;
  setTimeout(() => {
    game.advance();
    document.startViewTransition ? document.startViewTransition(showLevel) : showLevel();
  }, 1800);
}

/** Where a letter sits, in percent of the wheel. */
function center(tile) {
  const angle = (game.tiles.indexOf(tile) / game.tiles.length) * 2 * Math.PI - Math.PI / 2;
  return [50 + Math.cos(angle) * 34, 50 + Math.sin(angle) * 34];
}

function element(className, text = "") {
  const view = document.createElement("div");
  view.className = className;
  view.textContent = text;
  return view;
}

function drag(event) {
  const wheel = $("wheel").getBoundingClientRect();
  // Fast swipes skip letters unless the points between frames are read too.
  const moves = event.getCoalescedEvents?.() ?? [];
  for (const { clientX, clientY } of moves.length ? moves : [event]) {
    finger = [((clientX - wheel.left) / wheel.width) * 100, ((clientY - wheel.top) / wheel.height) * 100];
    const tile = game.tiles.find((tile) => {
      const [x, y] = center(tile);
      return Math.hypot(x - finger[0], y - finger[1]) < 12;
    });
    if (tile) game.touch(tile);
  }
  update();
}

let pointer = null;
$("wheel").addEventListener("pointerdown", (event) => {
  if (pointer !== null || event.target.closest("button")) return;
  pointer = event.pointerId;
  $("wheel").setPointerCapture(pointer);
  drag(event);
});
$("wheel").addEventListener("pointermove", (event) => {
  if (event.pointerId === pointer) drag(event);
});
$("wheel").addEventListener("lostpointercapture", () => {
  pointer = finger = null;
  submit();
});

$("shuffle").addEventListener("click", () => {
  game.shuffle();
  update();
});
$("hint").addEventListener("click", () => {
  if (game.isComplete) return;
  game.hint();
  update();
  finishIfComplete();
});

// Safari zooms on a double tap even with touch-action: none.
addEventListener("touchend", (event) => {
  event.preventDefault();
  event.target.closest("button")?.click();
}, { passive: false });

addEventListener("keydown", (event) => {
  if (event.metaKey || event.ctrlKey || event.altKey) return;
  const tile = game.tiles.find((tile) => tile.letter === event.key.toUpperCase() && !game.selection.includes(tile));
  if (tile) game.touch(tile);
  else if (event.key === "Backspace") game.selection.pop();
  else if (event.key === "Enter" && game.selection.length) {
    event.preventDefault();
    return submit();
  }
  update();
});

addEventListener("resize", () => drawScenery($("scenery"), game.number));

showLevel();
finishIfComplete();
navigator.serviceWorker?.register("sw.js");
