// The status line of the collector.

/**
 * Builds the progress line shown while the collector works.
 *
 * @param done - jobs finished, successfully or not
 * @param total - jobs planned
 * @param notes - extra pieces shown after the count, empty ones are skipped
 * @returns one line, without a newline
 *
 * @example
 * progressLine(176, 464, ["weather Sétif", "", "waiting 40s"]);
 * // "███████░░░░░░░░░░░░░ 37%  176/464 · weather Sétif · waiting 40s"
 */
export function progressLine(done: number, total: number, notes: string[]) {
  const share = total === 0 ? 1 : Math.min(done / total, 1);
  const filled = Math.floor(share * 20);
  const bar = "█".repeat(filled) + "░".repeat(20 - filled);
  const count = `${Math.floor(share * 100)}%  ${done}/${total}`;
  return [`${bar} ${count}`, ...notes.filter(Boolean)].join(" · ");
}

/**
 * Keeps the progress line at the bottom of the terminal.
 * When the output is a file (`> backfill.log`), each new line is appended instead.
 *
 * @example
 * const status = statusLine();
 * status.draw("10%  1/10"); // shown, then overwritten by the next draw
 * status.print("retrying"); // a message that stays, above the line
 */
export function statusLine() {
  const live = process.stdout.isTTY;
  let last = "";
  return {
    draw(line: string) {
      if (live) process.stdout.write(`\r\x1b[2K${line.slice(0, process.stdout.columns - 1)}`);
      else if (line !== last) console.log(line);
      last = line;
    },
    print(message: string) {
      if (live) process.stdout.write("\r\x1b[2K");
      console.log(message);
    },
    end() {
      if (live) process.stdout.write("\n"); // keep the last line on screen
    },
  };
}
